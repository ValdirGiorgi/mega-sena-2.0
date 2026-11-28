import 'dart:io';
import 'dart:typed_data';

/// Quantos jogos diferentes existem escolhendo [r] números de 1 a [n].
///
/// Pra Mega-Sena (60 escolhe 6) dá 50.063.860. Aquele numerão do vídeo do Iberê.
int totalDeCombinacoes(int n, int r) {
  _validar(n, r);
  return _c(n, r);
}

/// C(n, r) sem validação (aceita r = 0), usado nas contas de posição.
int _c(int n, int r) {
  if (r < 0 || r > n) return 0;
  var total = 1;
  // C(n, r) = n! / (r! * (n - r)!), calculado sem estourar nada no caminho.
  for (var i = 1; i <= r; i++) {
    total = total * (n - r + i) ~/ i;
  }
  return total;
}

/// Todas as combinações de [r] números de 1 a [n], em ordem crescente.
///
/// Na v1 eu guardava tudo numa `List` gigante antes de gravar. Aqui é um
/// gerador: ele entrega um jogo de cada vez e esquece o anterior. Memória
/// praticamente zero, não importa se são 3 jogos ou 50 milhões.
Iterable<List<int>> combinacoes(int n, int r) sync* {
  _validar(n, r);
  final jogo = List<int>.generate(r, (i) => i + 1); // [1, 2, 3, 4, 5, 6]
  while (true) {
    yield List.unmodifiable(jogo);
    if (!_proximo(jogo, n)) return;
  }
}

/// Em qual linha do arquivo (começando em 1) o [jogo] aparece.
///
/// Na v1 a gente abria um arquivo de 1 GB e dava Ctrl+F. Aqui é conta.
int posicaoDoJogo(List<int> jogo, int n) {
  final r = jogo.length;
  final ordenado = [...jogo]..sort();
  _validarJogo(ordenado, n);
  var posicao = 0;
  var anterior = 0;
  for (var i = 0; i < r; i++) {
    // Soma todos os jogos que começam com um número menor neste ponto.
    for (var x = anterior + 1; x < ordenado[i]; x++) {
      posicao += _c(n - x, r - i - 1);
    }
    anterior = ordenado[i];
  }
  return posicao + 1;
}

/// O caminho contrário: qual jogo está na linha [linha] (começando em 1).
List<int> jogoNaPosicao(int linha, int n, int r) {
  final total = totalDeCombinacoes(n, r);
  if (linha < 1 || linha > total) {
    throw RangeError.range(linha, 1, total, 'linha');
  }
  var resto = linha - 1;
  final jogo = <int>[];
  var x = 1;
  for (var i = 0; i < r; i++) {
    while (true) {
      final bloco = _c(n - x, r - i - 1);
      if (resto < bloco) break;
      resto -= bloco;
      x++;
    }
    jogo.add(x);
    x++;
  }
  return jogo;
}

/// Formata um jogo do jeito que ele fica no arquivo: `04 08 15 16 23 42`.
///
/// Os zeros à esquerda são de propósito: assim dá pra procurar no arquivo
/// com `grep "04 08 15 16 23 42"` sem achar coisa errada.
String formatarJogo(List<int> jogo, int n) {
  final largura = '$n'.length;
  return jogo.map((x) => '$x'.padLeft(largura, '0')).join(' ');
}

/// Resultado de uma geração completa.
class ResultadoDaGeracao {
  const ResultadoDaGeracao({
    required this.jogos,
    required this.bytes,
    required this.tempo,
  });

  final int jogos;
  final int bytes;
  final Duration tempo;
}

/// Grava todas as combinações em [caminho], uma por linha.
///
/// Escreve os bytes direto num buffer de 4 MB e despeja no disco quando
/// enche. Nada de `List` com 50 milhões de listas dentro (oi, v1 👋).
///
/// [aoProgredir] é chamado de tempos em tempos com quantos jogos já foram.
ResultadoDaGeracao gerarArquivo({
  required String caminho,
  int n = 60,
  int r = 6,
  void Function(int feitos, int total)? aoProgredir,
}) {
  _validar(n, r);
  final total = totalDeCombinacoes(n, r);
  final largura = '$n'.length;
  final tamanhoDaLinha = r * (largura + 1); // números + espaços + '\n'

  // Tabela pronta com os dígitos de cada número, pra não converter
  // int -> String 300 milhões de vezes.
  final digitos = List<Uint8List>.generate(n + 1, (x) {
    return Uint8List.fromList('$x'.padLeft(largura, '0').codeUnits);
  });

  const espaco = 0x20, quebra = 0x0A;
  const tamanhoDoBuffer = 4 * 1024 * 1024;
  final buffer = Uint8List(tamanhoDoBuffer);
  var usado = 0;

  final relogio = Stopwatch()..start();
  final arquivo = File(caminho).openSync(mode: FileMode.write);
  final jogo = List<int>.generate(r, (i) => i + 1);
  var feitos = 0;
  var bytes = 0;
  final avisarACada = total < 100 ? 1 : total ~/ 100;

  try {
    while (true) {
      if (usado + tamanhoDaLinha > tamanhoDoBuffer) {
        arquivo.writeFromSync(buffer, 0, usado);
        bytes += usado;
        usado = 0;
      }
      for (var i = 0; i < r; i++) {
        final d = digitos[jogo[i]];
        for (var k = 0; k < largura; k++) {
          buffer[usado++] = d[k];
        }
        buffer[usado++] = i == r - 1 ? quebra : espaco;
      }
      feitos++;
      if (aoProgredir != null && feitos % avisarACada == 0) {
        aoProgredir(feitos, total);
      }
      if (!_proximo(jogo, n)) break;
    }
    arquivo.writeFromSync(buffer, 0, usado);
    bytes += usado;
  } finally {
    arquivo.closeSync();
  }

  relogio.stop();
  return ResultadoDaGeracao(
      jogos: feitos, bytes: bytes, tempo: relogio.elapsed);
}

/// Avança [jogo] pra próxima combinação. Retorna `false` quando acabou.
///
/// É o mesmo "odômetro" de sempre: acha o número mais à direita que ainda
/// pode subir, sobe ele, e arruma os da frente logo em seguida.
/// Sem recursão, então não tem pilha pra estourar.
bool _proximo(List<int> jogo, int n) {
  final r = jogo.length;
  var i = r - 1;
  while (i >= 0 && jogo[i] == n - r + i + 1) {
    i--;
  }
  if (i < 0) return false;
  jogo[i]++;
  for (var j = i + 1; j < r; j++) {
    jogo[j] = jogo[j - 1] + 1;
  }
  return true;
}

void _validar(int n, int r) {
  if (n < 1) throw ArgumentError.value(n, 'n', 'precisa ser pelo menos 1');
  if (r < 1 || r > n) {
    throw ArgumentError.value(r, 'r', 'precisa estar entre 1 e $n');
  }
}

void _validarJogo(List<int> ordenado, int n) {
  for (var i = 0; i < ordenado.length; i++) {
    if (ordenado[i] < 1 || ordenado[i] > n) {
      throw ArgumentError(
          'O número ${ordenado[i]} não existe (vai de 1 a $n).');
    }
    if (i > 0 && ordenado[i] == ordenado[i - 1]) {
      throw ArgumentError('O número ${ordenado[i]} apareceu repetido.');
    }
  }
}
