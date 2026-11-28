# Meu Ciclo
**Tecnologia, acolhimento e proteção no enfrentamento à violência contra a mulher**

App Flutter (Android + iOS). Por fora, um acompanhador de ciclo menstrual funcional.
Por dentro, uma área secreta com provas criptografadas, SOS, contatos, análise de risco e assistente.

## 1. Criar o projeto e instalar

```bash
flutter create --org br.edu.unifran --project-name meu_ciclo .   # dentro desta pasta, gera android/ e ios/
flutter pub get
flutter test
flutter run
```
> `flutter create .` não sobrescreve `lib/` nem `pubspec.yaml`.

## 2. Android — `android/app/src/main/AndroidManifest.xml`
Dentro de `<manifest>`, antes de `<application>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.CALL_PHONE"/>
<uses-permission android:name="android.permission.USE_BIOMETRIC"/>
<queries>
  <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="tel"/></intent>
  <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="sms"/></intent>
</queries>
```
Em `<application>`, deixe `android:label="Meu Ciclo"`.
Em `android/app/build.gradle`: `minSdkVersion 23` (ou `minSdk = 23`).
Em `MainActivity.kt`, troque `FlutterActivity` por `FlutterFragmentActivity` (exigido pelo local_auth).
Para impedir capturas de tela, adicione em `onCreate`: `window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)`.

## 3. iOS — `ios/Runner/Info.plist`
```xml
<key>CFBundleDisplayName</key><string>Meu Ciclo</string>
<key>NSCameraUsageDescription</key><string>Usada para tirar fotos dentro do app.</string>
<key>NSMicrophoneUsageDescription</key><string>Usado para gravar áudios dentro do app.</string>
<key>NSLocationWhenInUseUsageDescription</key><string>Usada para registrar e compartilhar sua localização.</string>
<key>NSFaceIDUsageDescription</key><string>Usado para desbloquear o app.</string>
<key>NSPhotoLibraryUsageDescription</key><string>Usado para escolher fotos.</string>
<key>LSApplicationQueriesSchemes</key><array><string>tel</string><string>sms</string></array>
```
Em `ios/Podfile`: `platform :ios, '13.0'`. Rodar `cd ios && pod install`. Compilar para iOS exige Mac com Xcode.

## 4. Estrutura
```
lib/
  main.dart                      rotas: login → perguntas/instruções → app de ciclo
  core/        theme.dart, constants.dart
  data/        models.dart, database.dart (SQLite + SQLCipher)
  services/    auth, crypto (AES-256-GCM), cycle_logic, risk (análise), sos, evidence
  features/
    onboarding/  auth_screen, setup_screen (perguntas + instruções únicas)
    cycle/       cycle_shell (Hoje, Calendário, Sobre nós)
    secret/      pin_gate, secret_shell, secret_home (SOS), evidence, risk, assistant, more
test/risk_test.dart
```

## 5. Como a área secreta é acessada
- Segurar o ícone da gota (topo) por 3 s, ou tocar 3x em "Sobre nós".
- 1º acesso cria PIN de 6 dígitos; depois PIN ou biometria.
- Sai sozinha ao ir para segundo plano; "Sair rápido" volta ao app de ciclo.

## 6. Segurança implementada
- Banco SQLite criptografado (SQLCipher); senha aleatória guardada no Keychain/Keystore.
- Fotos/áudios: AES-256-GCM, pasta privada do app, nada vai para a galeria; arquivo temporário é apagado.
- PIN e senha com hash SHA-256 + salt. Para produção, troque por PBKDF2/Argon2 e limite de tentativas com bloqueio.
- Nome/ícone neutro: nada no app denuncia a função secreta.

## 7. Limitações conhecidas (honestas)
- **SMS 100% automático:** iOS não permite; Android só com permissão SEND_SMS (a Play Store restringe). Hoje abre o SMS pronto com a localização e a pessoa toca em enviar.
- **Ligação direta 190:** Android liga na hora; iOS sempre pede confirmação do sistema.
- **IA:** roda local por regras (questionário ponderado + ocorrências). Para LLM, chame um back-end seu (Cloud Function) que fale com a API; nunca coloque chave de API no app.
- **Login Google / nuvem:** não incluído para o projeto compilar sem configuração. Próximo passo: `firebase_core`, `firebase_auth`, `google_sign_in` + `flutterfire configure`. Os dados sensíveis devem continuar locais ou criptografados antes de subir.
- O código **não foi compilado nem executado** no ambiente onde foi gerado. Rode `flutter analyze` e ajuste pequenas diferenças de versão de pacotes.
