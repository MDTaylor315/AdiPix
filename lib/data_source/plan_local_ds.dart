/*
// lib/data/sources/plan_local_data_source.dart

import 'package:adipix/models/plan_model.dart';
import 'package:hive/hive.dart';

class PlanLocalDataSource {
  // ... todo el código de Hive para savePlan, loadPlan, etc. va aquí ...
  static const String _boxName = 'planBox';
  static const String _currentPlanKey = 'currentPlan';

  // --- FUNCIÓN PARA GUARDAR EL PLAN ---
  Future<void> savePlan(PlanResponse plan) async {
    try {
      // 1. Abre la caja. Si no existe, la crea automáticamente.
      //    Le decimos que esta caja guardará objetos de tipo PlanResponse.
      final box = await Hive.openBox<PlanResponse>(_boxName);

      // 2. Guarda el objeto 'plan' usando una clave.
      //    Esto es como guardar un archivo con un nombre específico.
      await box.put(_currentPlanKey, plan);

      print("✅ Plan guardado en Hive exitosamente.");
    } catch (e) {
      print("❌ Error al guardar el plan en Hive: $e");
    }
  }

  // --- FUNCIÓN PARA CARGAR EL PLAN ---
  Future<PlanResponse?> loadPlan() async {
    try {
      // 1. Abre la misma caja.
      final box = await Hive.openBox<PlanResponse>(_boxName);

      // 2. Pide el objeto que fue guardado con nuestra clave.
      //    Si no existe nada con esa clave, devuelve null.
      final plan = box.get(_currentPlanKey);

      if (plan != null) {
        print("✅ Plan cargado desde Hive exitosamente.");
      } else {
        print("ℹ️ No se encontró ningún plan guardado en Hive.");
      }

      return plan;
    } catch (e) {
      print("❌ Error al cargar el plan desde Hive: $e");
      return null;
    }
  }

  // --- FUNCIÓN OPCIONAL PARA BORRAR EL PLAN ---
  Future<void> deletePlan() async {
    try {
      final box = await Hive.openBox<PlanResponse>(_boxName);
      await box.delete(_currentPlanKey);
      print("🗑️ Plan eliminado de Hive.");
    } catch (e) {
      print("❌ Error al eliminar el plan de Hive: $e");
    }
  }
}

*/
