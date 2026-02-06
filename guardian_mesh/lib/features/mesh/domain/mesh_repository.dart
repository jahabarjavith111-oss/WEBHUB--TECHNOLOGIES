abstract class MeshRepository {
  Future<void> startAdvertising();
  Future<void> startDiscovery();
  Future<void> stopMesh();
  Future<void> broadcastSos(String uuid);
  Stream<String> get onSosReceived;
}
