import 'dart:async';
import 'dart:io';

import 'package:mega_sena/mega_sena.dart';

const versao = '2.0.0';

const ajuda = '''
🎰 Mega-Sena 2.0: o programa que gera o próximo número da Mega-Sena.
   (Ele e todos os outros. Calma, você vai entender.)

Uso:
  dart run mega_sena <comando> [opções]

Comandos:
  gerar     Gera TODAS as combinações num arquivo. O próximo resultado
            está lá dentro, eu garanto.
  palpite   Modo "IA": analisa tudo e te dá um palpite. 🤖
  ajuda     Mostra esta mensagem.

Opções do gerar:
  -o, --saida <arquivo>   Onde salvar (padrão: mega_sena.txt)
  -n <número>             Até que número vai o volante (padrão: 60)
  -r <número>             Quantos números por jogo (padrão: 6)

Opções do palpite:
  --sem-suspense          Pula a "análise" e vai direto ao palpite.

Exemplos:
  dart run mega_sena gerar
  dart run mega_sena gerar -n 3 -r 2     # o teste do vídeo de 2022
  dart run mega_sena palpite

Artigo: https://blog.valdir.dev.br/pt-br/usei-ia-pra-gerar-o-proximo-numero-da-mega-sena
''';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stdout.write(ajuda);
    return;
  }

  final comando = args.first;
  final resto = args.skip(1).toList();

  try {
    switch (comando) {
      case 'gerar':
        _gerar(resto);
      case 'palpite':
        await _palpite(resto);
      case 'ajuda' || '-h' || '--help':
        stdout.write(ajuda);
      case '--version' || '-v':
        stdout.writeln('mega_sena $versao');
      default:
        stderr.writeln(
            'Comando "$comando" não existe. Veja: dart run mega_sena ajuda');
        exitCode = 64;
    }
  } on ArgumentError catch (e) {
    stderr.writeln('Ops: ${e.message}');
    exitCode = 64;
  } on FormatException catch (e) {
    stderr.writeln('Ops: ${e.message}');
    exitCode = 64;
  }
}

void _gerar(List<String> args) {
  var saida = 'mega_sena.txt';
  var n = 60;
  var r = 6;

  for (var i = 0; i < args.length; i++) {
    String valor() {
      if (i + 1 >= args.length) {
        throw FormatException('Faltou o valor de ${args[i]}.');
      }
      return args[++i];
    }

    switch (args[i]) {
      case '-o' || '--saida':
        saida = valor();
      case '-n':
        n = _numero(valor(), '-n');
      case '-r':
        r = _numero(valor(), '-r');
      default:
        throw FormatException('Não conheço a opção "${args[i]}".');
    }
  }

  final total = totalDeCombinacoes(n, r);
  stdout.writeln('🎰 Gerando o próximo resultado da Mega-Sena...');
  stdout.writeln('   (e mais ${_milhar(total - 1)} de brinde)\n');

  final resultado = gerarArquivo(
    caminho: saida,
    n: n,
    r: r,
    aoProgredir: (feitos, total) {
      if (!stdout.hasTerminal) return;
      final pct = feitos * 100 ~/ total;
      final barra = '█' * (pct ~/ 4) + '░' * (25 - pct ~/ 4);
      stdout.write('\r   $barra $pct%  ${_milhar(feitos)} jogos');
    },
  );
  if (stdout.hasTerminal) stdout.writeln();

  final segundos = resultado.tempo.inMilliseconds / 1000;
  stdout.writeln('''

✅ Pronto! ${_milhar(resultado.jogos)} combinações em ${segundos.toStringAsFixed(1)} s.
   Arquivo: $saida (${_tamanho(resultado.bytes)})

   O próximo resultado da Mega-Sena está aí dentro. Garantido. 😎
   Qual linha? Aí já é com a sorte.

   Duvida? Pega qualquer resultado que já saiu e procura. Ele tá lá:
     grep -n "${formatarJogo(jogoNaPosicao((total + 1) ~/ 2, n, r), n)}" $saida''');
}

Future<void> _palpite(List<String> args) async {
  final semSuspense = args.contains('--sem-suspense');
  for (final a in args) {
    if (a != '--sem-suspense') {
      throw FormatException('Não conheço a opção "$a".');
    }
  }

  stdout.writeln('🤖 Modo IA ativado. Prepare-se.\n');

  if (!semSuspense) {
    const quadros = ['⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'];
    for (final etapa in etapasDaAnalise) {
      for (var q = 0; q < 12; q++) {
        if (stdout.hasTerminal) {
          stdout.write('\r   ${quadros[q % quadros.length]} $etapa...');
        }
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }
      stdout.write(stdout.hasTerminal ? '\r   ✔ $etapa   \n' : '   ✔ $etapa\n');
    }
  }

  final p = gerarPalpite();
  final chance = p.chanceEmPorcentagem.toStringAsFixed(6).replaceAll('.', ',');

  stdout.writeln('''

   ✨ O PALPITE DA IA É: ${formatarJogo(p.jogo, 60)}

   Ele está na linha ${_milhar(p.linha)} do arquivo do "gerar".
   Chance de sair: 1 em ${_milhar(p.total)} ($chance%).

   🤫 Agora a verdade: a "IA" sorteou seis números. Só isso.
   Toda combinação tem exatamente a mesma chance, então nenhuma
   análise do mundo melhora esse número. Nem a da sua tia.''');
}

int _numero(String texto, String opcao) {
  final valor = int.tryParse(texto);
  if (valor == null) {
    throw FormatException('$opcao precisa ser um número, não "$texto".');
  }
  return valor;
}

String _milhar(int valor) {
  final s = '$valor';
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String _tamanho(int bytes) {
  if (bytes >= 1000 * 1000) return '${(bytes / 1e6).toStringAsFixed(0)} MB';
  if (bytes >= 1000) return '${(bytes / 1e3).toStringAsFixed(1)} KB';
  return '$bytes bytes';
}
