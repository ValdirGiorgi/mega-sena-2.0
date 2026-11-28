import 'dart:io';
import 'dart:math';

import 'package:mega_sena/mega_sena.dart';
import 'package:test/test.dart';

void main() {
  group('totalDeCombinacoes', () {
    test('Mega-Sena: o numerão do Iberê', () {
      expect(totalDeCombinacoes(60, 6), 50063860);
    });

    test('os testes do vídeo de 2022', () {
      expect(totalDeCombinacoes(3, 2), 3);
      expect(totalDeCombinacoes(10, 4), 210);
    });

    test('Quina e Lotofácil, de bônus', () {
      expect(totalDeCombinacoes(80, 5), 24040016);
      expect(totalDeCombinacoes(25, 15), 3268760);
    });

    test('recusa entrada sem sentido', () {
      expect(() => totalDeCombinacoes(6, 7), throwsArgumentError);
      expect(() => totalDeCombinacoes(0, 1), throwsArgumentError);
    });
  });

  group('combinacoes', () {
    test('1 a 3, de 2 em 2: igualzinho ao vídeo', () {
      expect(combinacoes(3, 2).toList(), [
        [1, 2],
        [1, 3],
        [2, 3],
      ]);
    });

    test('quantidade e ordem batem com a conta', () {
      final todas = combinacoes(10, 4).toList();
      expect(todas.length, 210);
      expect(todas.first, [1, 2, 3, 4]);
      expect(todas.last, [7, 8, 9, 10]);
    });
  });

  group('posicaoDoJogo e jogoNaPosicao', () {
    test('primeiro e último jogo da Mega', () {
      expect(posicaoDoJogo([1, 2, 3, 4, 5, 6], 60), 1);
      expect(posicaoDoJogo([55, 56, 57, 58, 59, 60], 60), 50063860);
      expect(jogoNaPosicao(1, 60, 6), [1, 2, 3, 4, 5, 6]);
      expect(jogoNaPosicao(50063860, 60, 6), [55, 56, 57, 58, 59, 60]);
    });

    test('bate com a ordem do gerador', () {
      var linha = 0;
      for (final jogo in combinacoes(12, 5)) {
        linha++;
        expect(posicaoDoJogo(jogo, 12), linha);
        expect(jogoNaPosicao(linha, 12, 5), jogo);
      }
    });

    test('ida e volta na Mega com jogos aleatórios', () {
      final rnd = Random(42);
      for (var i = 0; i < 1000; i++) {
        final linha = rnd.nextInt(50063860) + 1;
        final jogo = jogoNaPosicao(linha, 60, 6);
        expect(posicaoDoJogo(jogo, 60), linha);
      }
    });

    test('ordem dos números digitados não importa', () {
      expect(posicaoDoJogo([42, 4, 23, 8, 16, 15], 60),
          posicaoDoJogo([4, 8, 15, 16, 23, 42], 60));
    });

    test('recusa número repetido ou fora do volante', () {
      expect(() => posicaoDoJogo([1, 1, 2, 3, 4, 5], 60), throwsArgumentError);
      expect(() => posicaoDoJogo([1, 2, 3, 4, 5, 61], 60), throwsArgumentError);
    });
  });

  group('gerarArquivo', () {
    late Directory pasta;
    setUp(() => pasta = Directory.systemTemp.createTempSync('mega_'));
    tearDown(() => pasta.deleteSync(recursive: true));

    test('grava uma linha por jogo, com zero à esquerda', () {
      final caminho = '${pasta.path}/saida.txt';
      final r = gerarArquivo(caminho: caminho, n: 10, r: 4);
      final linhas = File(caminho).readAsLinesSync();

      expect(r.jogos, 210);
      expect(linhas.length, 210);
      expect(linhas.first, '01 02 03 04');
      expect(linhas.last, '07 08 09 10');
      expect(r.bytes, File(caminho).lengthSync());
    });

    test('o arquivo bate com o gerador e com a posição', () {
      final caminho = '${pasta.path}/saida.txt';
      gerarArquivo(caminho: caminho, n: 15, r: 6);
      final linhas = File(caminho).readAsLinesSync();
      final esperado =
          combinacoes(15, 6).map((j) => formatarJogo(j, 15)).toList();
      expect(linhas, esperado);
    });
  });

  group('palpite', () {
    test('seis números diferentes, de 1 a 60, na linha certa', () {
      for (var i = 0; i < 200; i++) {
        final p = gerarPalpite(aleatorio: Random(i));
        expect(p.jogo.length, 6);
        expect(p.jogo.toSet().length, 6);
        expect(p.jogo.every((x) => x >= 1 && x <= 60), isTrue);
        expect(jogoNaPosicao(p.linha, 60, 6), p.jogo);
      }
    });

    test('a chance é a mesma de qualquer outro jogo', () {
      final p = gerarPalpite(aleatorio: Random(1));
      expect(p.chanceEmPorcentagem, closeTo(0.000002, 0.0000001));
    });
  });
}
