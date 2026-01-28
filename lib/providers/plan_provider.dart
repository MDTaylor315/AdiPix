import 'package:adipix/models/plan_model.dart';
import 'package:adipix/services/api_service.dart';
import 'package:flutter/material.dart';
import 'auth_provider.dart';

class PlanProvider with ChangeNotifier {
  final AuthService authService;

  PlanResponse? _plan;
  bool _isLoading = false;
  String? _errorMessage;

  PlanResponse? get plan => _plan;
  bool get isLoading => _isLoading;
  bool get hasPlan => _plan != null;
  String? get errorMessage => _errorMessage;

  PlanProvider({required this.authService}) {
    loadPlanFromApi();
  }

  Future<void> loadPlanFromApi() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = authService.user;
      final response =
          await ApiService.authenticatedRequest<Map<String, dynamic>>(
        authService: authService,
        endpoint:
            'planes-avance/${user!.id}', // ⚠️ Ajusta según tu endpoint real
        method: 'GET',
        fromJson: (json) => json as Map<String, dynamic>,
      ).timeout(const Duration(seconds: 30));

      if (response.isSuccess && response.data != null) {
        _plan = PlanResponse.fromJson(response.data!);
        _errorMessage = null;
        debugPrint('✅ Plan cargado exitosamente desde API');
      } else {
        _errorMessage = response.error?.message ?? 'Error al cargar el plan';
        _plan = null;
        debugPrint('❌ Error al cargar plan: $_errorMessage');
      }
    } catch (e) {
      debugPrint('❌ Error al cargar el plan desde API: $e');
      _errorMessage = 'Error de conexión: ${e.toString()}';
      _plan = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  void setPlan(PlanResponse newPlan) {
    _plan = newPlan;
    _errorMessage = null;
    notifyListeners();
  }

  void clearPlan() {
    _plan = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> retry() async {
    await loadPlanFromApi();
  }
}
