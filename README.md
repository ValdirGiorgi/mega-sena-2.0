# Mega-Sena 2.0

**O programa que gera o próximo número da Mega-Sena.**
Garantido. Ele e todos os outros 50.063.860.

> A história completa (e a verdade por trás disso) está no blog:
> **[Usei IA pra gerar o próximo número da Mega-Sena (e funcionou)](https://blog.valdir.dev.br/pt-br/usei-ia-pra-gerar-o-proximo-numero-da-mega-sena)**

Em 2022 eu fiz a [versão 1.0](https://github.com/elite37oficial/Mega-Sena) e um
[vídeo no YouTube](https://www.youtube.com/watch?v=46ALH6cF4-c). Ela levou
**uma hora** e gerou um arquivo de **1 GB e pouco**. Esta é a 2.0, escrita junto com IA,
em Dart puro e sem nenhuma dependência.

| | v1.0 (2022) | v2.0 (2026) |
|---|---|---|
| Tempo pra gerar tudo | ~1 hora | ~2 segundos |
| Memória | todas as 50 milhões de listas de uma vez | ~50 MB |
| Achar um jogo no arquivo | Ctrl+F num arquivo de 1 GB | `grep`, ou a linha direto pelo palpite |
| Modo "IA" | não | sim (spoiler: é sorteio) |

## Como rodar

Você precisa do [Dart SDK](https://dart.dev/get-dart) (3.6 ou mais novo).

```bash
git clone https://github.com/USUARIO_GITHUB/mega-sena-2.0.git
cd mega-sena-2.0
dart pub get
```

### Gerar TODAS as combinações

```bash
dart run mega_sena gerar
```

Gera o `mega_sena.txt` com as 50.063.860 combinações, uma por linha, assim:

```text
01 02 03 04 05 06
01 02 03 04 05 07
...
55 56 57 58 59 60
```

São uns **900 MB**, então confere o espaço em disco antes.

Agora pega qualquer resultado que já saiu e procura:

```bash
grep -n "04 19 22 23 28 37" mega_sena.txt
# 16763922:04 19 22 23 28 37   ← concurso 3091, de 26/11/2026
```

Tá lá. Todos estão. Inclusive o próximo.

Quer ver o teste pequenininho do vídeo de 2022 (números de 1 a 3, de 2 em 2)?

```bash
dart run mega_sena gerar -n 3 -r 2 -o teste.txt
```

Dá pra brincar com outras loterias também: `-n 80 -r 5` é a Quina, `-n 25 -r 15` é a Lotofácil.

### Modo IA

```bash
dart run mega_sena palpite
```

Ele "analisa" números quentes e frios, consulta a fase da lua, pede opinião pro
cachorro... e te dá um palpite, junto com a linha onde ele está no arquivo e a chance
real dele sair.

No final ele conta a verdade. Não vou dar spoiler aqui. (Tá bom, vou: é sorteio.)

Use `--sem-suspense` se quiser pular o teatro.

### Compilar um executável

```bash
dart compile exe bin/mega_sena.dart -o mega_sena
./mega_sena gerar
```

## Como funciona (rapidinho)

- **Gerar:** em vez de recursão guardando tudo numa lista (v1), é um "odômetro". Começa em
  `01 02 03 04 05 06`, vai subindo o último número e, quando ele estoura, sobe o
  da esquerda. Cada jogo vai direto pro arquivo e a memória fica parada.
- **Linha de um jogo:** é conta de combinatória, não busca. Por isso o palpite já diz
  em que linha ele está, sem precisar abrir o arquivo de 900 MB.

O código está em [`lib/src/combinacoes.dart`](lib/src/combinacoes.dart) e
[`lib/src/palpite.dart`](lib/src/palpite.dart). Pra rodar os testes:

```bash
dart test
```

## Aviso sério (só um, prometo)

Isto aqui é uma brincadeira pra mostrar programação e matemática. **Nenhum programa
consegue prever a Mega-Sena.** Toda combinação tem a mesma chance: 1 em 50.063.860.
E jogar todas custaria uns R$ 300 milhões. Se for jogar, jogue por diversão e com
responsabilidade.

---

Feito por **Valdir Giorgi**, com IA dando uma mão.
Leia o artigo completo em
[blog.valdir.dev.br](https://blog.valdir.dev.br/pt-br/usei-ia-pra-gerar-o-proximo-numero-da-mega-sena).
