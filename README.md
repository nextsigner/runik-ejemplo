# runik-ejemplo · TV del mundo

App QML para [Runik](https://github.com/nextsigner/runik) que muestra **canales de televisión de todo el mundo**, con
las listas públicas de [iptv-org](https://github.com/iptv-org/iptv).

Runik es una aplicación de Android que abre apps hechas en QML desde GitHub.

## Probarla

1. **Instalar Runik** desde [Runik Releases](https://github.com/nextsigner/runik/releases/latest):
   - `..._arm64-v8a.apk`: celulares de 64 bits, casi todos los actuales.
   - `..._armeabi-v7a.apk`: equipos de 32 bits, como algunas radios Android de auto.
2. Abrir Runik, escribir `https://github.com/nextsigner/runik-ejemplo` y tocar **Actualizar**.
3. Tocar **DESCARGAR EL REPRODUCTOR RECOMENDADO** (23 MB, una sola vez): es
   [runik-video-plugin](https://github.com/nextsigner/runik-video-plugin). Sin él se usa el reproductor de Qt que trae
   Runik, que no abre algunos canales.

## Uso

- **Países**, **Idiomas** y **Temas**: se elige uno y aparecen sus canales. Arriba hay un buscador.
- **Buscar en todo el mundo**: todos los canales en una sola lista. Se descargan varios MB.
- **Favoritos**: se agregan con **FAVORITO** mientras se mira un canal.
- **Seguir con…**: el último canal que se miró.
- Mirando un canal, un toque muestra u oculta los controles.

| Tecla | Mirando un canal | En las listas |
|---|---|---|
| Arriba / Abajo | Canal anterior / siguiente | Recorrer |
| Izquierda / Derecha | Volumen | |
| Espacio | Pausa | |
| Intro | Mostrar u ocultar los controles | Abrir |
| F | Favorito | |
| A | Imagen: entera, llenar o estirar | |
| Escape | Volver | Volver |

## Por qué algunos canales no andan

La app no tiene canales propios: iptv-org junta enlaces públicos que manda la gente. Muchos se apagan o cambian de
dirección. Los que dicen *Puede estar bloqueado fuera de su país* suelen verse solo ahí, y otros no emiten todo el día.
Mirar televisión usa muchos datos: conviene el Wi-Fi.

## Archivos

- `main.qml`: abre `Iptv.qml` y, si falla, muestra el error para copiarlo.
- `Iptv.qml`: la app. `MotorQt.qml`: el reproductor de reserva.
- `m3u.js`: lee las listas. Se prueba con `node pruebas/m3u.js`.
- `listas.js`: países, idiomas y temas, en español.

Las apps anteriores (chat JSON y otras) quedaron en el historial de este repositorio.
