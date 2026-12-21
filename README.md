# MatyFrontMovil — App Móvil (Flutter)

Aplicación móvil de **MonitoreoMaty** en **Flutter** (Clean Architecture + Feature-first + Cubit) con selector inicial sin login (**Cuidadora** o **Abuela**).

## Modos de uso
- **Modo Abuela:** Pantalla única de solo lectura con letra grande (`20–24sp`), alto contraste y programación de alarmas locales exactas offline (`flutter_local_notifications` + `timezone`) sincronizadas con `GET /api/sync/abuela` mediante `Workmanager`.
- **Modo Cuidadora:** Pastillero con botón **"Ya se la di"**, visor de fórmulas `.png` con `InteractiveViewer`, citas y notas de evolución.

## Ejecución local
```bash
flutter pub get
flutter analyze
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```
