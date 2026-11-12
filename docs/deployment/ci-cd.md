# CI/CD

GitHub Actions. Todo workflow é reproduzível localmente por um script em `tools/ci/` — se só
roda no CI, é armadilha.

## Workflows

Existem hoje (2026-11-12):

| Workflow | Gatilho | Faz |
|---|---|---|
| `validate.yml` | todo push e PR | estrutura do repo, TODOs sem tarefa, mocks órfãos, placeholders vencidos, lint de docs e de links |
| `client-ci.yml` | PR e push que toca `apps/mobile`, `packages/shared` ou `tools/ci` | import, abertura do projeto, compilação de todos os scripts (`check_all_scripts.sh`), lint GDScript, testes GUT |
| `api-ci.yml` | só manual (`workflow_dispatch`) | Pest e PHPStan com Postgres+Redis de serviço. Desligado até `services/api` ter `composer.json` |

Planejados, ainda sem arquivo: `client-nightly.yml` (2 000 partidas, benchmarks de território,
build de validação Android), `build-android.yml` (AAB assinado), `build-ios.yml` (IPA e
TestFlight) e `release.yml` (release no GitHub com o CHANGELOG da versão). O teste de partidas
headless também não existe: o antigo `simulate.gd` só imprimia números fixos e foi para
`_arquivo/`.

## Godot no CI

Versão pinada em `.godot-version` (fonte única). O workflow baixa o mesmo build para editor e
export templates, com cache. Divergência entre a versão local e a do CI é erro, não aviso.

```yaml
- run: |
    GODOT_VERSION=$(cat .godot-version)
    ./tools/ci/setup_godot.sh "$GODOT_VERSION"
    godot --headless --path apps/mobile --import        # importa assets
    ./tools/ci/test-client.sh
```

## Gates de merge

Um PR só entra em `develop` com:

```text
[ ] validate.yml verde
[ ] client-ci.yml (ou api-ci.yml) verde
[ ] sem regressão de performance > 10 %
[ ] quality gate da fase marcado (quando o PR fecha uma fase)
[ ] revisão aprovada
```

## Secrets

| Secret | Uso |
|---|---|
| `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | assinatura |
| `IOS_CERT_P12`, `IOS_CERT_PASSWORD`, `IOS_PROVISIONING_PROFILE`, `APPLE_API_KEY` | assinatura e TestFlight |
| `API_DEPLOY_KEY` | deploy do backend |

Nenhum secret é impresso em log. Workflows de PR vindos de fork **não** têm acesso a secrets.

## Artefatos

Build de PR guarda: relatório de testes, relatório de benchmark, relatório de simulação e,
quando aplicável, o APK de debug — retenção de 14 dias.
