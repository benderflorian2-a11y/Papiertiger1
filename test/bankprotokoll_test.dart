import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:papiertiger/logic/bankzugang.dart';

Uint8List antwort(String klartext) => Uint8List.fromList(utf8.encode(base64.encode(latin1.encode(klartext))));

void main() {
  test('Rückmeldungen der Bank lesbar machen, ohne Daten', () {
    final a = antwort("HNHBK:1:3+000000000403+300+1+1'"
        "HIRMG:2:2+9050::Die Nachricht enthält Fehler.+9800::Dialog abgebrochen'"
        "HIRMS:3:2:4+3920::Zugelassene Verfahren.:913:912+9931::Anmeldename oder PIN ist falsch.'"
        "HIKAZ:4:7+DE00123456780000000000'");
    final z = bankRueckmeldungen(a);
    expect(z, contains('Allgemein 9050: Die Nachricht enthält Fehler.'));
    expect(z, contains('Allgemein 9800: Dialog abgebrochen'));
    expect(z, contains('Auftrag 9931: Anmeldename oder PIN ist falsch.'));
    expect(z.join(), isNot(contains('DE00')));
  });

  test('Base64 mit Zeilenumbrüchen und Müll ergibt keine Ausnahme', () {
    final mit = base64.encode(latin1.encode("HIRMG:2:2+0010::Nachricht entgegengenommen.'"));
    final umbruch = '${mit.substring(0, 10)}\n${mit.substring(10)}';
    expect(bankRueckmeldungen(Uint8List.fromList(utf8.encode(umbruch))), ['Allgemein 0010: Nachricht entgegengenommen.']);
    expect(bankRueckmeldungen(Uint8List.fromList([1, 2, 3])), isEmpty);
  });

  test('Fehlermeldung nennt Anmeldename und PIN', () {
    expect(bankFehlerText(ArgumentError('x')), contains('Eingabe prüfen'));
  });

  test('Nur echte Netzprobleme werden wiederholt', () {
    expect(nurNetzProblem("Failed host lookup: 'banking-wl3.s-fints-pt-wl.de': No address associated with hostname"), isTrue);
    expect(nurNetzProblem('Network is unreachable'), isTrue);
    expect(nurNetzProblem('Connection reset by peer'), isFalse); // Nachricht könnte schon angekommen sein
    expect(nurNetzProblem('Antwort 500'), isFalse);
  });
}
