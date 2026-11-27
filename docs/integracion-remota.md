# Sustituir MobileLab por un backend de producción

La app recibe `PlantRepository`; `main.dart` inyecta `MobileLabPlantRepository`. No existe un servicio alojado ni cuenta conectada.

1. Publica el DTO de `mobilelab/seeds/plants.json` en OpenAPI.
2. Implementa otro repositorio con cliente HTTPS inyectado.
3. Si hay cuentas, añade identidad breve, autorización por huerto y almacenamiento seguro; prueba 401/403/renovación cuando el contrato exista.
4. Usa versiones o `ETag` para evitar sobrescrituras entre dispositivos.
5. Migra únicamente datos autorizados; no uses semillas de demostración.
6. Cambia la composición en `main.dart`, conserva dominio/estado y añade pruebas contractuales.

El servidor debe validar tamaño, IDs, fechas, propiedad y retención. Nunca incrustes secretos administrativos.
