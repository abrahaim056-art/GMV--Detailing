# GMV Detailing Services – Sistema integral de gestión de citas
Sistema integral para la gestión de citas, servicios de autolavado y detallado automotriz, compuesto por un panel administrativo, una aplicación movil, una API REST y una base de datos centralizada 

**Materia:** Aplicaciones Web y Desarrollo de aplicaciones móviles · **Grupo:** LITIID41 · **Equipo 4**
**Universidad Tecnológica de Cancún**

**Integrantes:**
- Chong González Ronald Alexis
- García Alegría Didier Alberto
- May Garrido Julián Abraham
- Fernández Peraza Braulio Darío

---

## 1. Problema

GMV Detailing Services es una microempresa de lavado y detallado de vehículos en Conkal, Yucatan. Atiende entre 15 y 25 clientes al día y hoy lleva su agenda en una libreta de papel. Las citas llegan por llamada, mensajes sueltos de WhatsApp o directamente al local.

Esto provoca:
- Saturación en horas pico y tiempos de espera de 45 minutos a 2 horas.
- Errores y empalmes de horarios por las anotaciones manuales.
- Turnos perdidos por clientes que no se presentan ni avisan.
- Clientes que no saben cómo va el lavado de su vehículo.

**Solución de esta entrega:** Desarrollar un sistema integral que permita digitalizar citas y servicios de GMV Detailing Services mediante un panel administrativo dirigido al encargado , y una aplicación móvil dirigada a los clientes e invitados.
Ambas plataformas conectadas por media de una API REST y una base de datos en MySQL, permitiendo gestionar reservaciones, servicios, vehiculos, estados de atención y notificaciones 

---

## 2. Flujo seleccionado

**Nombre del proceso:** Atención de una cita de lavado, desde la solicitud hasta la entrega del vehículo.

**Objetivo:** que cada vehículo tenga un turno claro y un estado visible durante todo el servicio.

**Quién lo inicia:** el cliente, mediante una solicitud presencial,
llamada telefónica, WhatsApp o una reservación desde la aplicación móvil.

**Quién lo administra:** el encargado del negocio, desde el panel web.

**Estados:** Agendado → Recibido → En proceso → Terminado → Entregado. Salidas alternas: No se presentó y Cancelado.

**Posibles errores:** horario ocupado, datos incompletos, cliente que no llega, cancelación fuera de tiempo.

```mermaid
flowchart TD
  A([Inicio: el cliente solicita una cita]) --> B{¿Canal de solicitud?}
  B -->|Presencial, llamada o WhatsApp| C[El encargado captura los datos]
  B -->|Aplicación móvil| D[El cliente o invitado captura los datos]
  C --> E{¿Datos y servicios válidos?}
  D --> E
  E -->|No| F[Corregir datos]
  F --> E
  E -->|Sí| G{¿Horario de inicio disponible?}
  G -->|No| H[Seleccionar otro horario]
  H --> G
  G -->|Sí| I[Agendado]
  I --> J{¿Qué sucede con la cita?}
  J -->|No llega| K[No se presentó]
  J -->|Cancela| L[Cancelado]
  J -->|Llega| M[Recibido]
  M --> N[En proceso]
  N --> O[Terminado]
  O --> P[Entregado]
  K --> Q([Fin])
  L --> Q
  P --> Q
```

### Reglas de negocio que cambian la interfaz

| # | Regla | Efecto en la interfaz |
|---|-------|-----------------------|
| 1 | Una cita no puede usar un horario ocupado por otra cita vigente. | El formulario muestra error en "Horario". Las citas canceladas o no presentadas liberan su horario. |
| 2 | Una cita necesita al menos un servicio válido y la categoría del vehículo. | El formulario no deja guardar sin ambos. |
| 3 | Una cita en proceso o terminada no se puede cancelar. | Los botones de cancelar solo aparecen cuando el estado es "Agendado". |
| 4 | Las citas requiren  un teléfono o un correo de contacto. | El formulario pide al menos uno de los dos. |
| 5 | Los clientes e invitados no pueden agendar citas con fechas pasadas. | El selector de fechas restringe dias anteriores y valida horarios. |
| 6 | Las citas deben seguir estados permitidos. | El panel administrativo muestra acciones correspondientes al estado actual. |
| 7 | Los invitados deben propocionar sus datos personales y los de su vehículo. | El formulario muestra campos adicionales para nombre, teléfono, correo opcional, marca, modelo y año. |
| 8 | Los invitados pueden agendar citas sin tener una cuenta. | La aplicación permite acceder a la reservación sin iniciar sesión. |
| 9 | Los clientes registrados unicamente pueden acceder a sus propias citas. | La pantalla "Mis citas" unicamente muestra las reservaciones de la cuenta. |
| 10 | Los servicios seleccionados deben estar activos. | La aplicación movil muestra unicamente paquetes y servicios extra activos. |
| 11 | El precio y la duración estimada dependen de los servicios seleccionados . | El resumen de la reservación actualiza automáticamente el total y la duración. |
| 12 | Los cambios de estado generan notificaciones para el cliente. | La pantalla "Avisos" muestra actualizaciones y permite marcarlas como leidas |

---

## 3. Lista de interfaces
Panel administrativo web

| Interfaz | Usuario y objetivo | Datos que muestra | Acciones | Se conecta con |
|----------|--------------------|-------------------|----------|----------------|
| Inicio de sesión | Encargado; entrar al panel | Correo, contraseña, mensajes de error | Ingresar | Dashboard |
| Dashboard | Encargado; ver el día de un vistazo | Indicadores y citas pendientes de hoy | Ver detalle, ir a la agenda | Agenda, Detalle, Inicio de sesión |
| Agenda de citas | Encargado; consultar y filtrar citas | Lista de citas, estado, hora, servicios | Buscar, filtrar, abrir cita, registrar cita | Detalle, Nueva cita, Dashboard |
| Nueva cita | Encargado; registrar citas por llamada, WhatsApp o local | Formulario con cliente, contacto, vehículo, servicios, fecha y hora | Guardar, cancelar | Agenda |
| Detalle de cita | Encargado; avanzar el estado del vehículo | Datos completos de la cita y su estado | Cambiar estado, marcar no se presentó, cancelar | Agenda |
| Clientes | Encargado; Administrar la información de los clientes| Nombre, telefono, correo y fecha de registro | Registrar, consultar, editar y desactivar clientes | Dashboard y menu de navegación |
| Servicios | Encargado; administrar los servicios del negocio | Nombre, descripción, precio, duración, tipo y disponibilidad. | Registrar, editar, consultar y desactivar servicios. | Dashboar y menu de navegación |

Aplicación movil

| Interfaz | Usuario y objetivo | Datos que muestra | Acciones | Se conecta con |
|----------|--------------------|-------------------|----------|----------------|
| Inicio de sesión | Cliente; acceder a su cuenta personal. | Correo, contraseña y mensajes de validación. | Iniciar sesión, registrarse o entrar como invitado. | Inicio, Registro. |
| Registro | Cliente; crear una cuenta. | Nombre, teléfono, correo y contraseña. | Capturar datos y registrar cuenta. | Inicio de sesión. |
| Inicio | Cliente e invitado; consultar los servicios y funcionalidades disponibles. | Servicios, información general y citas activas cuando existe una sesión. | Consultar servicios, agendar cita y acceder al catálogo. | Agendar cita, Catálogo de vehículos, Mis citas, Avisos, Perfil. |
| Agendar cita | Cliente e invitado; reservar un servicio. | Vehículos, paquetes, servicios extras, fecha, hora, precio y duración estimada. | Seleccionar servicios, elegir horario y confirmar reservación. Los invitados capturan sus datos de contacto y vehículo. | Registrar vehículo, Inicio, Mis citas. |
| Registrar vehículo | Cliente registrado; asociar un vehículo a su cuenta. | Marca, modelo y año. | Capturar datos y registrar vehículo. | Agendar cita. |
| Mis citas | Cliente registrado; consultar y gestionar sus reservaciones. | Próximas citas, historial, vehículos, servicios y estados. | Consultar citas, abrir detalles y agendar nuevas reservaciones. | Detalle de cita, Agendar cita, Inicio, Avisos, Perfil. |
| Detalle de cita | Cliente registrado; consultar la información de una reservación. | Fecha, hora, vehículo, servicios, estado, precio y duración estimada. | Consultar información y cancelar citas agendadas. | Mis citas. |
| Avisos | Cliente registrado; mantenerse informado sobre sus reservaciones. | Notificaciones, mensajes, contador de avisos sin leer y fecha de recepción. | Consultar avisos, filtrar y marcar uno o todos como leídos. | Inicio, Mis citas, Perfil. |
| Perfil | Cliente registrado; consultar y administrar su información personal. | Nombre, teléfono, correo, vehículos e indicadores de citas. | Actualizar teléfono y cerrar sesión. | Inicio, Mis citas, Avisos, Inicio de sesión. |
| Catálogo de vehículos | Cliente e invitado; consultar las marcas admitidas por el establecimiento. | Listado de las diez marcas disponibles. | Consultar marcas y acceder al formulario de reservación. | Inicio, Agendar cita. |

### Mapa de navegación
```mermaid
flowchart LR
    L[Inicio de sesión] --> D[Dashboard]
    D <--> A[Agenda de citas]
    D <--> C[Clientes]
    D <--> S[Servicios]
    D --> T[Detalle de cita]
    A --> T
    A --> N[Nueva cita]
    N --> A
    T --> A
    D -->|Cerrar sesión| L
```


El encabezado con el menú aparece en todas las pantallas internas, así que desde cualquier lugar se puede ir a Dashboard, Agenda, Nueva cita o cerrar sesión.

### 3.4. Mapa de navegación móvil

```mermaid
flowchart TD
    L[Inicio de sesión] --> R[Registro]
    R --> L
    L -->|Iniciar sesión| H[Inicio]
    L -->|Entrar como invitado| H
    H --> A[Agendar cita]
    H <--> C[Catálogo de vehículos]
    C --> A
    A <-->|Con sesión| V[Registrar vehículo]
    A -->|Confirmación de invitado| H
    A -->|Confirmación con sesión| M[Mis citas]
    H <--> M
    H <--> N[Avisos]
    H <--> P[Perfil]
    M <--> T[Detalle de cita]
    M --> A
    P -->|Cerrar sesión| L
```

## 4. Tecnologías
- Frontend
- React 18 + TypeScript
- Vite
- Tailwind CSS 4

### Backend
- Node.js
- Express
- TypeScript
- API REST

### Frontend Movil
- Dart
- Flutter
- HTTP

### Persistencia
- MySQL 8
- MySQL Workbrench

### Seguridad
- JSON Web Token (JWT)
- bcrypt

Las versiones exactas de las dependencias se consultan en los archivos `package.json` y `movil/pubspec.yaml` del repositorio.


## 5. Sistema visual

| Elemento | Decisión |
|----------|----------|
| Color principal | Rojo `#C90000` (botones, enlaces y menú activo). |
| Color secundario | Negro `#000000` y gris oscuro `#292D2C`. |
| Encabezado | Gris oscuro `#292D2C` con texto blanco `#FFFFFF`. |
| Fondo de página | Gris claro `#F5F5F5`, tarjetas blancas `#FFFFFF` y bordes `#E5E7EB`. |
| Estados | Cada estado cuenta con su propio color para facilitar su identificación. |
| Errores | Rojo `#B91C1C` / rojo oscuro `#991B1B`. |
| Éxito | Verde `#15803D` para confirmaciones y operaciones exitosas. |
| Tipografía | Tipografía del sistema, priorizando la legibilidad. |
| Foco | Anillo rojo `#C90000` visible en botones, enlaces y campos. |
| Iconografía | Iconos representativos de los servicios, vehículos y navegación. |
| Componentes | Botones, tarjetas, formularios y etiquetas de estado reutilizables. |
| Navegación web | Menú de navegación para acceder a los módulos administrativos. |
| Navegación móvil | Barra de navegación inferior: Inicio, Mis citas, Avisos y Perfil. |
| Enfoque web | Mobile First: diseño adaptable mediante `sm:`, `md:` y `lg:` de Tailwind CSS. |
| Enfoque móvil | Diseño adaptable a diferentes tamaños de pantalla mediante Flutter. |
| Identidad visual | Diseño consistente entre ambas plataformas, basado en la imagen comercial de GMV Detailing Services. |

## 6. Estructura del proyecto

```
GMV--Detailing/
├── backend/
│   ├── sql/
│   ├── src/
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── middleware/
│   │   ├── repositories/
│   │   ├── routes/
│   │   ├── scripts/
│   │   ├── types/
│   │   ├── utils/
│   │   ├── app.ts
│   │   └── index.ts
│   ├── .env.example
│   └── package.json
│
├── movil/
│   ├── android/
│   ├── lib/
│   │   ├── providers/
│   │   ├── screens/
│   │   ├── widgets/
│   │   └── main.dart
│   └── pubspec.yaml
│
├── src/
│   ├── components/
│   ├── pages/
│   ├── services/
│   ├── App.tsx
│   └── main.tsx
│
├── docs/
├── package.json
├── .gitignore
└── README.md
```

## 7. Interacciones y estados de la interfaz

- **Carga:** durante las consultas y solicitudes a la API REST.
- **Vacío:** cuando no existen citas, vehículos o notificaciones que mostrar.
- **Error:** credenciales incorrectas, datos incompletos, horarios ocupados o problemas de conexión.
- **Éxito:** registro de cuentas, vehículos, citas y cambios de estado.
- **Confirmación:** antes de cancelar una cita o realizar operaciones relevantes.
- **Validaciones:** comprobación de datos requeridos y formatos permitidos.
- **Notificaciones:** avisos internos relacionados con los cambios de estado de las citas.
- **Accesibilidad web:** etiquetas de formularios, foco visible, mensajes de validación y navegación por teclado.

## 8. Instalación y ejecución
### Requisitos

- Git.
- Node.js y npm (versión compatible con las dependencias del proyecto).
- MySQL 8 y MySQL Workbench.
- SDK de Flutter (incluye Dart).
- Android Studio, SDK de Android y un emulador o dispositivo Android para ejecutar la aplicación móvil.
### 8.1. Obtener el repositorio

```bash
git clone <URL-DEL-REPOSITORIO>
cd gmv-detailing

```
### 8.2. Base de datos

En MySQL Workbench, crear o seleccionar la base de datos `gmv_detailing` y ejecutar `backend/sql/esquema.sql` 

### 8.3. Backend (puerto 3000)

Desde la raíz del proyecto, en PowerShell:

```powershell
cd backend
Copy-Item .env.example .env
npm install
```

Configurar las variables de conexión de MySQL y `JWT_SECRET` en `.env` antes de iniciar el servidor. Si ya existe el archivo `.env`, no sobrescribirlo. Mantener las credenciales fuera del repositorio.

```powershell
npm run dev
```

API local: `http://localhost:3000/api`.
### 8.4. Panel administrativo web (puerto 5173)

En otra terminal, desde la raíz del repositorio:

```powershell
npm install
npm run dev
```

Abrir `http://localhost:5173` e iniciar sesión con una cuenta de encargado creada para el entorno local. No utilizar credenciales de demostración en producción.


5. **Aplicación movil**
```bash
cd movil
flutter pub get
flutter devices
flutter run
```
Para el emulador android, utilizamos la dirección de la API `http://10.0.2.2:3000/api`


**CORS:** la API acepta los orígenes de `CORS_ORIGIN` en `backend/.env` (por defecto `http://localhost:5173`). Si la variable no existe, acepta cualquiera.

**Pruebas del backend:** `cd backend && npm test` (no necesitan la base de datos).

Abrir la dirección que muestra la terminal (normalmente `http://localhost:5173`).

**Datos de prueba para entrar:** `admin@gmv.com` / `1234`

## 9. Pruebas de responsividad

### Pruebas funcionales

| Funcionalidad | Resultado |
|---------------|-----------|
| Registro de clientes | Correcto |
| Inicio de sesión | Correcto |
| Registro de vehículos | Correcto |
| Reservación de clientes registrados | Correcto |
| Reservación de invitados | Correcto |
| Cancelación de citas | Correcto |
| Consulta del historial | Correcto |
| Consulta de notificaciones | Correcto |
| Marcar notificaciones como leídas | Correcto |
| Almacenamiento de citas en MySQL | Correcto |
| Integración entre web y móvil | Por verificar integralmente |

## 10. Arquitectura e integración

GMV Detailing Services utiliza una arquitectura cliente-servidor organizada en tres capas: presentación, lógica de negocio y persistencia de datos.

### 10.1. Diagrama de arquitectura

```mermaid
flowchart TD
    subgraph Presentacion["Capa de presentación"]
        A["Panel web - React + TypeScript"]
        B["App móvil - Flutter + Dart"]
    end
    A <-->|"HTTP / JSON - JWT en rutas protegidas"| C
    B <-->|"HTTP / JSON - JWT en rutas protegidas"| C
    subgraph Logica["Lógica de negocio - API REST - Node.js + Express + TypeScript"]
        C["Rutas"]
        C <--> D["Controladores"]
        D <--> E["Reglas de negocio"]
        D <--> F["Repositorios"]
    end
    subgraph Persistencia["Capa de persistencia"]
        G[("MySQL 8 - gmv_detailing")]
    end
    F <-->|"SQL"| G
    classDef frontend fill:#FFFFFF,stroke:#C90000,color:#000000
    classDef backend fill:#292D2C,stroke:#C90000,color:#FFFFFF
    classDef database fill:#C90000,stroke:#991B1B,color:#FFFFFF
    class A,B frontend
    class C,D,E,F backend
    class G database
```