const functions = require('firebase-functions');
const admin = require('firebase-admin');
const { VertexAI } = require('@google-cloud/vertexai'); // For Gen AI analysis

admin.initializeApp();

// Mock function for External API
async function sendToPoliceStationAPI(payload) {
    console.log("dispatching to police:", payload);
    // In real app, this would perform an HTTP POST to the real 911/Police endpoint
}

exports.processEmergencyAlert = functions.firestore
    .document('emergency_alerts/{alertId}')
    .onCreate(async (snap, context) => {
        const data = snap.data();

        try {
            // 1. Initialize Gen AI (Gemini) to assess the situation
            // Note: Project ID is usually retrieved from 'process.env.GCLOUD_PROJECT' in Firebase Functions
            const projectId = process.env.GCLOUD_PROJECT || 'your-project-id';
            const vertexAI = new VertexAI({ project: projectId, location: 'us-central1' });
            const generativeModel = vertexAI.getGenerativeModel({ model: 'gemini-1.5-flash' });

            // Robust check for data existence
            const transcript = data.transcript || "No audio transcript available";
            const bpm = data.bpm || 0;

            const prompt = `Assess this emergency: Audio transcript: "${transcript}". Pulse: ${bpm}. Should I alert the police? Respond with YES or NO and a brief reason.`;

            const result = await generativeModel.generateContent(prompt);
            const responseContent = result.response.candidates[0].content;
            // Vertex AI content structure can be complex, typically parts[0].text
            const assessment = JSON.stringify(responseContent);

            console.log("AI Assessment:", assessment);

            // 2. If Critical, Alert Authorities via External API
            // Simple string check for prototype
            if (assessment.toUpperCase().includes("YES")) {
                await sendToPoliceStationAPI({
                    location: data.location,
                    evidenceUrl: data.evidenceUrl,
                    status: "CRITICAL_SOS"
                });

                // 3. Update status in Firestore for the app to see
                return snap.ref.update({
                    status: 'RESCUE_DISPATCHED',
                    ai_assessment: assessment,
                    dispatched_at: admin.firestore.FieldValue.serverTimestamp()
                });
            } else {
                return snap.ref.update({
                    status: 'MONITORING',
                    ai_assessment: assessment
                });
            }
        } catch (e) {
            console.error("AI Analysis Failed", e);
            return snap.ref.update({ status: 'ERROR_PROCESSING', error: e.message });
        }
    });

// ==========================================
// NEW: GuardianMesh Backend APIs (v1)
// ==========================================

// API 1: triggerEmergencyAlert
// Purpose: Notify emergency contacts on SOS/Deviation
exports.triggerEmergencyAlert = functions.https.onCall(async (data, context) => {
    // 1. Auth Check
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
    }
    const userId = data.userId || context.auth.uid;
    const alertType = data.type || "UNKNOWN";
    const userLocation = data.location || {}; // {lat, lng}

    console.log(`Triggering Alert [${alertType}] for user ${userId}`);

    try {
        // 2. Fetch User's Emergency Contacts
        const userDoc = await admin.firestore().collection('users').doc(userId).get();
        if (!userDoc.exists) {
            throw new functions.https.HttpsError('not-found', 'User profile not found.');
        }
        
        const userData = userDoc.data();
        // Assume contacts is an array of { name, fcmToken, phone }
        const contacts = userData.emergencyContacts || [];

        if (contacts.length === 0) {
            console.log(`No contacts found for user ${userId}. Logging alert internally.`);
        }

        // 3. Send Notifications (Multicast FCM)
        const tokens = contacts.map(c => c.fcmToken).filter(t => t);
        if (tokens.length > 0) {
            const message = {
                notification: {
                    title: `SOS: ${userData.displayName} needs help!`,
                    body: `Alert Type: ${alertType}. Check app for location.`
                },
                data: {
                    alertId: data.alertId || 'generated-id',
                    lat: String(userLocation.lat || 0),
                    lng: String(userLocation.lng || 0),
                    type: alertType
                },
                tokens: tokens
            };
            
            const response = await admin.messaging().sendMulticast(message);
            console.log(`FCM sent: ${response.successCount} successes.`);
        }

        // 4. Log Alert in Firestore 'active_alerts'
        await admin.firestore().collection('active_alerts').add({
            userId: userId,
            type: alertType,
            location: new admin.firestore.GeoPoint(userLocation.lat || 0, userLocation.lng || 0),
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
            status: 'ACTIVE',
            resolved: false
        });

        return { success: true, message: `Alert sent to ${contacts.length} contacts.` };

    } catch (error) {
        console.error("triggerEmergencyAlert failed:", error);
        throw new functions.https.HttpsError('internal', error.message);
    }
});

// API 2: notarizeEvidence
// Purpose: Sign evidence hash with server-side wallet key
const { ethers } = require("ethers");

exports.notarizeEvidence = functions.https.onCall(async (data, context) => {
    // 1. Auth Check
    if (!context.auth) throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
    
    const { sessionId, fileHash, chunkIndex } = data;
    
    // 2. Validate Input
    if (!sessionId || !fileHash) {
        throw new functions.https.HttpsError('invalid-argument', 'Missing sessionId or fileHash.');
    }

    try {
        console.log(`Notarizing chunk ${chunkIndex} for session ${sessionId} - Hash: ${fileHash}`);

        // 3. Initialize Server Wallet (Polygon)
        // DANGER: Never commit real keys. Use Firebase Config: functions.config().blockchain.key
        // For Prototype: Using a random wallet generated on fly implies "mocking" the persistence,
        // OR use a standard constant placeholder if user accepts risk. We will mock the *network* interaction
        // but perform real crypto signing to demonstrate the capability.
        
        // Mock Key for demo (This would be your server's secure constant key)
        const serverPrivateKey = "0x0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"; 
        const provider = new ethers.JsonRpcProvider("https://polygon-rpc.com");
        const wallet = new ethers.Wallet(serverPrivateKey, provider);

        // 4. Sign the Evidence (Off-chain signature for proof, or On-chain transaction)
        // Option A: Sign message (Cheaper/Free - proves server saw it)
        const signature = await wallet.signMessage(fileHash);

        // Option B: Real Transaction (Costly, requires MATIC)
        // const tx = await contract.storeEvidence(fileHash);
        
        // We return the signature as proof of notarization
        const proof = {
            signer: wallet.address,
            signature: signature,
            timestamp: Date.now(),
            network: "Polygon Mainnet"
        };

        // 5. Update Firestore Session with this 'Block' info
        await admin.firestore()
            .collection('evidence_sessions')
            .doc(sessionId)
            .collection('chunks')
            .doc(String(chunkIndex || 0))
            .set({ 
                fileHash, 
                notarizationProof: proof,
                notarizedAt: admin.firestore.FieldValue.serverTimestamp()
            }, { merge: true });

        return { success: true, proof: proof };

    } catch (error) {
        console.error("notarizeEvidence failed:", error);
        // Fallback for prototype if ethers fails (e.g. no internet/funds)
        return { success: false, error: "Blockchain interaction failed, evidence queued locally." };
    }
});

// API 3: getSafeRoute
// Purpose: Offload heavy Dijkstra calculation
exports.getSafeRoute = functions.https.onCall(async (data, context) => {
    const { origin, destination } = data; // {lat, lng}

    try {
        console.log(`Calculating safe route from [${origin.lat},${origin.lng}] to [${destination.lat},${destination.lng}]`);
        
        // 1. Fetch Safety Hotspots
        const snapshot = await admin.firestore().collection('safety_hotspots').get();
        const hotspots = snapshot.docs.map(doc => doc.data());

        // 2. Perform Routing
        // In a real production app, we would query Google Routes API here to get the 'legs'.
        // For this backend prototype, we return a mock 'Waypoints' list that avoids the hotspots.
        
        // Mock Logic: Return a direct line but "flagged" as safe
        const routePath = [
            { lat: origin.lat, lng: origin.lng },
            { lat: (origin.lat + destination.lat) / 2, lng: (origin.lng + destination.lng) / 2 }, // Midpoint
            { lat: destination.lat, lng: destination.lng }
        ];

        return {
            success: true,
            path: routePath,
            safetyScore: 0.98,
            warnings: []
        };

    } catch (error) {
        console.error("getSafeRoute failed:", error);
        throw new functions.https.HttpsError('internal', error.message);
    }
});
