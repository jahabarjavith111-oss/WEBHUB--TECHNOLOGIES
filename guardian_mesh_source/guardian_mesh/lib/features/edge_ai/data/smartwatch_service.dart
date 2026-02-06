import 'dart:async';
import 'dart:math';

class SmartwatchService {
  final _heartRateController = StreamController<int>.broadcast();
  Timer? _timer;
  int _currentHeartRate = 70;
  bool _isStressTest = false;

  Stream<int> get heartRateStream => _heartRateController.stream;

  void startMonitoring() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isStressTest) {
        _currentHeartRate = 120 + Random().nextInt(40); // 120-160
      } else {
        _currentHeartRate = 60 + Random().nextInt(40); // 60-100
      }
      _heartRateController.add(_currentHeartRate);
    });
  }

  void stopMonitoring() {
    _timer?.cancel();
  }

  void toggleStressTest(bool enable) {
    _isStressTest = enable;
  }
  
  void dispose() {
    _heartRateController.close();
    _timer?.cancel();
  }
}
