# Conecta Hot Petro

Aplicativo de fidelidade do Hot Petro Auto Posto, em Flutter, para o iOS 26 ou superior e o Android 14 ou superior. Projeto Integrador V-A do curso de Análise e Desenvolvimento de Sistemas da PUC Goiás.

## Pré-requisitos

| Ferramenta | Uso |
|---|---|
| Flutter 3.47.7 | Aplicativo |
| Docker Desktop e Supabase CLI | Banco local |
| Xcode 27.1 ou Android SDK 36 | Simulador, emulador ou aparelho |

## Rodar localmente

Copie o `conecta.env.example` para `conecta.env` e preencha as chaves. Na pilha local, o `SUPABASE_URL` é `http://127.0.0.1:54321`, e o `supabase status` mostra a `SUPABASE_PUBLISHABLE_KEY`.

Cada comando roda em um terminal próprio, na raiz do repositório.

```sh
supabase start
supabase functions serve
flutter run --dart-define-from-file=conecta.env
```

O `supabase start` aplica as migrações e o seed. No emulador do Android, troque `127.0.0.1` por `10.0.2.2` no `conecta.env`.

## Usuários de teste

| Usuário | Papel | Senha |
|---|---|---|
| `admin` | Administrador | `123123` (trocada no primeiro login) |
| `frentista` | Frentista | `123123` (trocada no primeiro login) |
| `529.982.247-25` | Cliente | `123123` |

Os operadores só entram com o servidor do posto ligado.

## Instalar no aparelho

Use o mesmo `conecta.env`, com as chaves do Supabase publicado e do posto.

| Aparelho | Comando |
|---|---|
| Android | `flutter build apk --release --dart-define-from-file=conecta.env` e `flutter install -d <aparelho>` |
| iPhone | Escolha a equipe em Signing & Capabilities no `ios/Runner.xcworkspace` e rode `flutter run --release -d <aparelho> --dart-define-from-file=conecta.env` |

## Servidor do posto

No computador do posto, com o Windows:

1. Instale o PowerShell 7 e copie o `station/station-server.ps1` para a pasta `C:\ConectaStation`.
2. Crie nessa pasta o arquivo `station.key`, com a chave do posto.
   1. A chave do posto é o segredo com que o servidor assina o desafio que o aplicativo envia para confirmar a rede da loja. O mesmo valor vai no `STATION_KEY` do `conecta.env` e no segredo `STATION_KEY` das Edge Functions do Supabase publicado.
   2. Para gerar a chave, abra o PowerShell na pasta `C:\ConectaStation` e rode o comando abaixo. Ele grava no `station.key` uma chave aleatória de 64 caracteres hexadecimais.

      ```powershell
      $bytes = [byte[]]::new(32); [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes); -join ($bytes | ForEach-Object { $_.ToString('x2') }) | Set-Content -NoNewline station.key
      ```

   3. Copie a chave para o `STATION_KEY` do `conecta.env` e registre o segredo com `supabase secrets set STATION_KEY=<chave>`. Um aplicativo gerado com outra chave não reconhece o posto.
3. Fixe o endereço IP desse computador no roteador. Esse endereço é o `STATION_SERVER_HOST`.
4. No PowerShell 7 aberto como administrador, libere a porta 80 na rede privada com `New-NetFirewallRule -DisplayName "Conecta - servidor do posto" -Direction Inbound -Protocol TCP -LocalPort 80 -Profile Private -Action Allow`.
5. Na mesma janela, registre e inicie a tarefa que mantém o servidor ligado:

   ```powershell
   $acao = New-ScheduledTaskAction -Execute 'C:\Program Files\PowerShell\7\pwsh.exe' -Argument '-NoProfile -File C:\ConectaStation\station-server.ps1'
   $gatilho = New-ScheduledTaskTrigger -AtStartup
   $conta = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
   $ajustes = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Seconds 0) -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
   Register-ScheduledTask -TaskName 'Conecta - servidor do posto' -Action $acao -Trigger $gatilho -Principal $conta -Settings $ajustes
   Start-ScheduledTask -TaskName 'Conecta - servidor do posto'
   ```

A tarefa roda em segundo plano e volta a rodar sempre que o computador é ligado. A rede Wi-Fi da loja precisa estar marcada como privada no Windows.

## Testes

| Comando | Verifica |
|---|---|
| `flutter test` | O aplicativo |
| `flutter test integration_test -d <aparelho>` | Os fluxos completos |
| `tool/integrate.sh` | Tudo, inclusive a qualidade do código, o banco (PostgreSQL 18 com pgTAP), as Edge Functions (Deno) e o servidor do posto (PowerShell 7 com Pester) |

## Autor

Desenvolvido por Philipe Pedrosa (https://github.com/philipepedrosa).
