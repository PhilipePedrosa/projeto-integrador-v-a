# Conecta Hot Petro

Aplicativo de fidelidade do Hot Petro Auto Posto, em Flutter, para o iOS 27 ou superior e o Android 14 ou superior. Projeto Integrador V-A do curso de Análise e Desenvolvimento de Sistemas da PUC Goiás.

## Pré-requisitos

| Ferramenta | Uso |
|---|---|
| Flutter 3.47.7 | Aplicativo |
| Docker Desktop e Supabase CLI | Banco local |
| Xcode 27.1 ou Android SDK 36 | Simulador, emulador ou aparelho |

## Rodar localmente

Cada comando roda em um terminal próprio, na raiz do repositório.

```sh
supabase start
supabase functions serve
flutter run --dart-define=SUPABASE_URL=http://127.0.0.1:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=<chave publicável> --dart-define=STATION_KEY=<chave do posto>
```

O `supabase start` aplica as migrações e o seed, e o `supabase status` mostra a chave publicável. No emulador do Android, troque `127.0.0.1` por `10.0.2.2`.

## Usuários de teste

| Usuário | Papel | Senha |
|---|---|---|
| `admin` | Administrador | `123123` (trocada no primeiro login) |
| `frentista` | Frentista | `123123` (trocada no primeiro login) |

Os operadores só entram com o servidor do posto ligado.

## Testes

| Comando | Verifica |
|---|---|
| `flutter test` | O aplicativo |
| `flutter test integration_test -d <aparelho>` | Os fluxos completos |
| `tool/integrate.sh` | Tudo, inclusive a qualidade do código, o banco (PostgreSQL 18 com pgTAP), as Edge Functions (Deno) e o servidor do posto (PowerShell 7 com Pester) |

## Autor

Desenvolvido por Philipe Pedrosa (https://github.com/philipepedrosa).
