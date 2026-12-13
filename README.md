<p align="center">
  <img src="assets/images/logo1.png" alt="Logo de MEDITIBASOSA" width="160">
</p>

<h1 align="center">MEDITIBASOSA</h1>

<p align="center">
  Aplicación móvil para <b>administrar y recordar los medicamentos</b> de adultos mayores de Tibasosa, Boyacá.
</p>

> Proyecto académico de Ingeniería de Software · Corporación Universitaria Iberoamericana.
> Prototipo funcional para Android, desarrollado en **Dart** con **Flutter**.

---

## 1. ¿Qué es MEDITIBASOSA?

Muchos adultos mayores de las zonas rurales toman varios medicamentos al día y deben recordar qué tomar, cuánto y a qué hora. MEDITIBASOSA les ayuda a **registrar sus medicamentos, programar horarios, recibir recordatorios y llevar un historial de lo que tomaron**, con una interfaz sencilla, de letra grande y botones amplios.

Todo funciona **en el propio celular**: los datos se guardan localmente y los recordatorios no dependen de internet ni de servidores externos.

## 2. Funcionalidades

| Pantalla | Qué permite hacer | Archivo |
|---|---|---|
| **00 · Inicio de sesión** | Entrar con usuario y contraseña; botón de ayuda | `features/auth/login_screen.dart` |
| **01 · Inicio** | Saludo según la hora, progreso del día, próxima toma con el botón «Ya lo tomé» y lista «Más tarde» | `features/home/home_screen.dart` |
| **02 · Mis medicamentos** | Ver la lista, abrir el detalle de cada medicamento, cambiar su horario o eliminarlo (pide PIN) | `features/medications/medications_screen.dart` |
| **03 · Agregar medicamento** | Formulario con validación: nombre, concentración, presentación, cantidad por toma, vía y notas (paso 1 de 2) | `features/medications/add_medication_screen.dart` |
| **04 · Horario de toma** | Elegir los días, la hora y si suena la alarma (paso 2 de 2, o edición de un horario existente) | `features/schedules/schedule_config_screen.dart` |
| **05 · Recordatorio** | «Ya lo tomé», «Recordarme en 10 minutos» o «No lo tomé»; se abre al tocar la notificación | `features/reminder/reminder_screen.dart` |
| **06 · Horarios** | Horarios agrupados por días, con «Cambiar horario» y «Añadir horario» | `features/schedules/schedules_screen.dart` |
| **07 · Historial de tomas** | Consulta por semana o por mes, con flechas para cambiar de período y el estado de cada toma | `features/history/history_screen.dart` |

**Otras funciones**
- **PIN de seguridad de 4 dígitos** para acciones delicadas (eliminar un medicamento o cambiar un horario).
- **Notificaciones locales** semanales con sonido y vibración, y posposición de 10 minutos.
- **Estados de una toma:** tomada, no tomada, pospuesta o sin registro.
- Contraseña y PIN guardados como **hash**, nunca en texto plano.

## 3. Tecnologías

| Componente | Tecnología |
|---|---|
| Lenguaje y marco de trabajo | Dart · Flutter (Material 3) |
| Base de datos local | SQLite (`sqflite`) |
| Recordatorios | `flutter_local_notifications` y `timezone` |
| Seguridad | `crypto` (hash SHA-256) |
| Fechas y textos en español | `intl` y `flutter_localizations` |
| Ícono de la app | `flutter_launcher_icons` |

## 4. Arquitectura

El código está organizado en capas. Las pantallas solo hablan con los repositorios y los servicios; **no escriben consultas SQL**.

```
lib/
├── main.dart                   # arranque: base de datos, notificaciones, idioma y rutas
├── core/                       # tema, constantes, formatos y seguridad
├── data/
│   ├── database.dart           # esquema SQLite (6 tablas) y datos de demostración
│   ├── models/                 # Usuario, AdultoMayor, Medicamento, Tratamiento, Recordatorio, Historial
│   └── repositories/           # Repositorio<T> abstracto y un repositorio por entidad
├── services/                   # auth_service, pin_service, notification_service
└── features/                   # una carpeta por módulo (auth, home, medications, schedules, reminder, history)
```

**Flujo de navegación**

```mermaid
flowchart LR
  L[00 Inicio de sesión] --> S[Barra inferior]
  S --> H[01 Inicio]
  S --> M[02 Mis medicamentos]
  S --> HO[06 Horarios]
  S --> HI[07 Historial]
  M --> A[03 Agregar medicamento] --> C[04 Horario de toma]
  M --> C
  HO --> C
  H --> R[05 Recordatorio]
  N((Notificación)) --> R
```

**Base de datos local (6 tablas)**

```mermaid
erDiagram
  USUARIO ||--o{ ADULTO_MAYOR : registra
  ADULTO_MAYOR ||--o{ TRATAMIENTO : tiene
  MEDICAMENTO ||--o{ TRATAMIENTO : se_usa_en
  TRATAMIENTO ||--o{ RECORDATORIO : programa
  RECORDATORIO ||--o{ HISTORIAL : registra
```

| Tabla | Contenido |
|---|---|
| `usuario` | Datos de acceso (clave y PIN como hash) |
| `adulto_mayor` | Persona que toma los medicamentos |
| `medicamento` | Nombre, concentración, presentación y vía de administración |
| `tratamiento` | Relaciona a la persona con el medicamento: cantidad por toma, fecha de inicio y notas |
| `recordatorio` | Hora y días de cada toma, y si suena la alarma |
| `historial` | Lo que ocurrió con cada toma programada |

## 5. Programación orientada a objetos

| Concepto | Dónde se aplica |
|---|---|
| **Clases y objetos** | Los modelos de `data/models/` representan las entidades del problema |
| **Encapsulamiento** | Atributos `final`, conversión `toMap`/`fromMap` dentro de cada modelo, estado de pantalla privado |
| **Abstracción** | `Repositorio<T>` define guardar, listar, actualizar y eliminar sin conocer la tabla |
| **Herencia** | Seis repositorios extienden `Repositorio<T>`; las pantallas extienden clases de Flutter |
| **Polimorfismo** | Cada repositorio sobrescribe `tabla`, `columnaId`, `aMapa` y `desdeMapa` |
| **Patrones de diseño** | Singleton (`AppDatabase`, `AuthService`, `NotificationService`) y Observador (`refrescoGlobal`) |

## 6. Cómo ejecutarlo

### Requisitos
- [Flutter](https://docs.flutter.dev/get-started/install) **3.44 o superior** (el proyecto se desarrolló con Flutter 3.50.3 y Dart 3.14.3).
- Android Studio con el SDK de Android, o Visual Studio Code con las extensiones de Flutter y Dart.
- Un emulador Android o un celular con la depuración USB activada.

Comprueba tu instalación con `flutter doctor`. La sección **Android toolchain** debe aparecer con ✓. El error de *Visual Studio* se puede ignorar: la app es solo para Android.

### Pasos
```bash
git clone https://github.com/<usuario>/Proyecto_MEDITIBASOSA.git
cd Proyecto_MEDITIBASOSA
flutter pub get
flutter devices      # debe aparecer tu emulador o celular Android
flutter run
```
La primera compilación puede tardar varios minutos.

> Ejecuta la app **en Android**. En Windows, Chrome o Edge no funcionan la base de datos local ni las notificaciones.

### Usuario de demostración
La primera vez que se abre, la app crea datos de ejemplo (se desactivan con `sembrarDatosDemo = false` en `lib/core/constants.dart`):

| Dato | Valor |
|---|---|
| Usuario | `maria` |
| Contraseña | `maria123` |
| PIN | `1234` |

Incluye tres medicamentos (Losartán, Metformina y Atorvastatina) con sus horarios y el historial de ayer. Si cambias el esquema de datos o quieres empezar de cero, desinstala la app del dispositivo para que se vuelvan a crear.

### Permisos de notificaciones en Android
Para que los recordatorios suenen, el archivo `android/app/src/main/AndroidManifest.xml` debe incluir estos permisos antes de `<application>`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

y estos receptores dentro de `<application>`:

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter>
    <action android:name="android.intent.action.BOOT_COMPLETED"/>
    <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
    <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
    <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
  </intent-filter>
</receiver>
```

La compatibilidad con las librerías de Java (*desugaring*) ya está configurada en `android/app/build.gradle.kts`.

## 7. Pruebas

```bash
flutter test
```

| Archivo | Qué comprueba |
|---|---|
| `test/modelos_test.dart` | Hash de claves, días y horas de un recordatorio, conversión de modelos y estados de una toma |
| `test/add_medication_test.dart` | Validación de campos obligatorios y paso al horario |
| `test/medications_test.dart` | Resúmenes de horas y frecuencia, y la pantalla «Mis medicamentos» |

## 8. Limitaciones conocidas y trabajo futuro

- **Cifrado:** la contraseña y el PIN se guardan como hash, pero la base de datos SQLite todavía **no está cifrada**.
- **Puntualidad de las alarmas:** se usan alarmas no exactas, por lo que Android puede retrasarlas unos minutos para ahorrar batería. Las alarmas exactas requieren un permiso adicional.
- **Usuarios:** la versión actual funciona con el usuario de demostración; no incluye registro de cuentas ni recuperación de contraseña.
- **Respaldo:** no hay copia de seguridad ni sincronización con otros dispositivos.
- **Plataforma:** solo Android; iOS queda fuera del alcance del piloto.
- **Mejoras posibles:** cifrado de la base de datos, alarmas exactas, registro de usuarios, copia de respaldo local y pruebas de integración en dispositivos reales.

## 9. Alcance del piloto

Solo Android · datos locales (SQLite) · sin notificaciones a terceros · interfaz accesible para adultos mayores · tratamiento de datos conforme a la **Ley 1581 de 2012** (protección de datos personales).

## 10. Equipo

- Ingrith Ducuara Castro
- Johan David Guillen Becerra
- Andrea Julieth Silva Silva
- Johan Steven Córdoba Mauna

Proyecto de Software · Ingeniería de Software · Corporación Universitaria Iberoamericana.
Uso exclusivamente académico.
