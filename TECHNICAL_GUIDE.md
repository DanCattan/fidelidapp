# 📘 Guía Técnica FidelidApp (Foolproof Edition)

Esta guía ha sido diseñada para que seas capaz de entender, operar y gestionar **FidelidApp** de manera autónoma, resolviendo dudas técnicas y manejando la infraestructura sin depender de nadie.

---

## 🏗️ Arquitectura del Proyecto

FidelidApp utiliza **Clean Architecture**, lo que significa que el código está separado en capas para que sea fácil de mantener.

### 📁 Estructura de Carpetas (`lib/`)
*   **`domain/` (El "Cerebro"):** Contiene las reglas de negocio puras. Entidades (clases de datos) y Casos de Uso (qué puede hacer la app). No sabe nada de Firebase ni de pantallas.
*   **`data/` (Los "Servicios"):** Aquí se conectan los datos. Contiene los **DTOs** (cómo se guardan los datos en Firestore) y los repositorios.
*   **`presentation/` (La "Cara"):** Todo lo visual.
    *   `screens/`: Pantallas completas.
    *   `widgets/`: Componentes pequeños reutilizables.
    *   `viewmodels/`: Los "Notifiers" (Riverpod) que manejan el estado y la lógica de la pantalla.
*   **`core/` (Los "Cimientos"):** Configuraciones globales, sistema de logs, inyección de dependencias (GetIt) y estilos de la app.

---

## 📂 Archivos Maestro (Lo que debes conocer)

Si te preguntan dónde está "X", probablemente esté aquí:

| Funcionalidad | Ubicación del Archivo/Carpeta |
| :--- | :--- |
| **Niveles y EXP** | `lib/domain/entities/commerce_tier.dart` |
| **Lógica de Regalos** | `lib/core/services/surprise_gift_evaluator.dart` |
| **Rutas (Navegación)** | `lib/core/router/app_router.dart` |
| **Conexiones Firebase** | `lib/main_common.dart` |
| **Colores y Fuentes** | `lib/core/theme/` |
| **Pantalla Detalle Local** | `lib/presentation/screens/commerce/commerce_detail_screen.dart` |

---

## ⚡ Comandos Habituales (Consola)

Debes ejecutarlos siempre parándote en la raíz del proyecto (`c:\Users\danca\fidelidapp`).

### 🛠️ Desarrollo Local
1.  **Iniciar Emuladores (BASE DE DATOS LOCAL):**
    ```bash
    firebase emulators:start
    ```
    *   *Uso:* Se usa para tener una base de datos de prueba sin afectar a los usuarios reales.
    *   *URL Local:* `http://localhost:4000` (Aquí puedes ver la base de datos en tiempo real mientras programas).

2.  **Correr la App (Modo DEV):**
    ```bash
    flutter run --flavor dev lib/main_dev.dart
    ```
    *   *Uso:* Lanza la app conectada a los emuladores locales.

3.  **Limpiar la App (Si algo falla raro):**
    ```bash
    flutter clean
    flutter pub get
    ```
    *   *Uso:* Borra archivos temporales. Soluciona el 90% de los errores de compilación.

### 🚀 Despliegue (Producción)
1.  **Subir Cambios a Firebase (Cloud Functions/Reglas):**
    ```bash
    firebase deploy
    ```
2.  **Build de Android (APK/AAB):**
    ```bash
    flutter build apk --flavor prod
    ```

---

## ☁️ Consola de Firebase

Para gestionar usuarios reales, base de datos en la nube y configuraciones de seguridad:

*   **URL Principal:** [console.firebase.google.com](https://console.firebase.google.com/)
*   **Secciones clave:**
    *   **Authentication:** Lista de correos y UIDs de usuarios.
    *   **Firestore Database:** Donde viven los datos (Commerces, Clients, Loyalty Programs).
    *   **App Check:** Donde activamos la seguridad para evitar ataques.
    *   **Functions:** Donde se ejecutan los procesos automáticos (como procesar un QR).

---

## 💡 Glosario y Conceptos Técnicos

*   **Flavor (Sabor):** Tenemos `dev` (desarrollo local) y `prod` (producción real). Nunca borres datos en `prod` por accidente.
*   **Riverpod:** Es el sistema que hace que cuando cambias algo en la base de datos, la pantalla se actualice sola ("Reactive").
*   **Dependency Injection (GetIt):** Es como un almacén global donde la app pide cosas (ej: el servicio de logs o la instancia de Firestore).
*   **Hot Restart (Mayúscula 'R'):** Reinicia la app por completo. Se usa cuando haces cambios grandes.
*   **Hot Reload (minúscula 'r'):** Actualiza solo lo visual en 1 segundo.

---

## 🆘 ¿Qué hacer si...?

**1. Los cambios no se ven en la pantalla:**
Asegúrate de hacer un **Hot Restart** (Mayúscula R en la terminal) o reinicia los emuladores si cambiaste las reglas de Firestore.

**2. Error de "Permission Denied":**
Suele ser que **App Check** está bloqueando la conexión o que no has iniciado sesión correctamente en el emulador.

**3. Los textos salen con caracteres raros (como Ã±):**
Asegúrate de que el archivo se guardó con codificación **UTF-8**. Si vuelve a pasar, avísame y correremos el script de limpieza.

---
> [!TIP]
> Guarda este documento. Si alguien te pregunta "¿Dónde está la lógica de las recompensas?", tú respondes: "En la capa de Dominio, bajo las entidades y use\_cases". ¡Parecerás un experto!
