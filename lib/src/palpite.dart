import 'dart:math';

import 'combinacoes.dart';

/// As "etapas da análise" que o modo IA mostra na tela.
///
/// Spoiler: nenhuma delas acontece de verdade. 🤫
const etapasDaAnalise = [
  'Carregando todas as combinações na rede neural',
  'Calculando números quentes e frios dos últimos sorteios',
  'Consultando a fase da lua e o horóscopo do apresentador',
  'Treinando o modelo com a intuição da sua tia',
  'Aplicando deep learning bem deep mesmo',
  'Removendo números que "nunca saem" (eles saem, tá?)',
  'Pedindo uma segunda opinião pro cachorro',
];

/// Um palpite do "modo IA".
class Palpite {
  const Palpite({required this.jogo, required this.linha, required this.total});

  /// Os números sorteados, em ordem crescente.
  final List<int> jogo;

  /// Em qual linha do arquivo completo esse jogo está.
  final int linha;

  /// Quantos jogos existem no total.
  final int total;

  /// A chance real desse palpite sair, em porcentagem.
  double get chanceEmPorcentagem => 100 / total;
}

/// Gera um palpite "com inteligência artificial".
///
/// Na real é um sorteio. Qualquer combinação tem exatamente a mesma chance
/// de sair, então sortear é a coisa mais honesta que um programa pode fazer.
Palpite gerarPalpite({int n = 60, int r = 6, Random? aleatorio}) {
  final sorteador = aleatorio ?? Random.secure();
  final total = totalDeCombinacoes(n, r);
  final escolhidos = <int>{};
  while (escolhidos.length < r) {
    escolhidos.add(sorteador.nextInt(n) + 1);
  }
  final jogo = escolhidos.toList()..sort();
  return Palpite(jogo: jogo, linha: posicaoDoJogo(jogo, n), total: total);
}
