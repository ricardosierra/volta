# Build Artifacts

> **Status: NÃO EXECUTADO.** Revisado em 2026-12-24, na preparação da v0.5.0. A versão anterior
> deste arquivo afirmava a existência de pacotes Android e iOS da v0.1.0 num repositório S3. Nada no repositório sustenta isso, e o texto foi retirado.

O AAB sai de `./tools/ci/build_android.sh release` em `dist/android/volta.aab`, fora do git, e é
conferido por `./tools/ci/check_release_build.sh`. Não há pacote de iOS.
