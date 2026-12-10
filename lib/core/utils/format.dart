/// Formata um valor em reais: `12.5` → `R$ 12,50`.
String formatBrl(double value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

const _accented = 'áàâãäéèêëíìîïóòôõöúùûüç';
const _plain = 'aaaaaeeeeiiiiooooouuuuc';

/// Normaliza para pesquisa: minúsculas e sem acentos.
String searchFold(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    final i = _accented.indexOf(char);
    buffer.write(i == -1 ? char : _plain[i]);
  }
  return buffer.toString();
}

/// Só dígitos: `(54) 99911-0001` → `54999110001`.
String digitsOnly(String input) => input.replaceAll(RegExp(r'\D'), '');

/// `dd/MM/yyyy` → `yyyy-MM-dd` (formato canónico da API).
/// Devolve o input inalterado se não tiver 10 caracteres.
String brDateToIso(String br) {
  if (br.length != 10) return br;
  final d = br.substring(0, 2);
  final m = br.substring(3, 5);
  final y = br.substring(6, 10);
  return '$y-$m-$d';
}

/// `yyyy-MM-dd` → `dd/MM/yyyy` para exibição.
String isoToBrDate(String? iso) {
  if (iso == null || iso.length < 10) return iso ?? '';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
}

/// Telefone canónico (`5554999110001` ou `54999110001`) → `(54) 99911-0001`.
String formatBrPhone(String phone) {
  var d = digitsOnly(phone);
  if ((d.length == 12 || d.length == 13) && d.startsWith('55')) {
    d = d.substring(2);
  }
  if (d.length == 11) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
  }
  if (d.length == 10) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
  }
  return phone;
}

/// Telefone digitado (10–11 dígitos, com ou sem 55) → canónico `55…`.
String toCanonicalPhone(String input) {
  final d = digitsOnly(input);
  if (d.length == 10 || d.length == 11) return '55$d';
  return d;
}

/// `03516947063` → `035.169.470-63`.
String maskCpf(String cpf) {
  final d = digitsOnly(cpf);
  if (d.length != 11) return cpf;
  return '${d.substring(0, 3)}.${d.substring(3, 6)}.'
      '${d.substring(6, 9)}-${d.substring(9)}';
}

final _emailRe = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

bool isValidEmail(String input) => _emailRe.hasMatch(input.trim());

/// Identificador de login: email **ou** telefone com 10–11 dígitos
/// (com ou sem DDI 55).
bool isValidLoginIdentifier(String input) {
  final v = input.trim();
  if (v.contains('@')) return isValidEmail(v);
  final d = digitsOnly(v);
  final local = d.startsWith('55') && d.length >= 12 ? d.substring(2) : d;
  return local.length == 10 || local.length == 11;
}

/// Normaliza o identificador para o fio: email em minúsculas ou telefone
/// canónico.
String canonicalIdentifier(String input) {
  final v = input.trim();
  if (v.contains('@')) return v.toLowerCase();
  return toCanonicalPhone(v);
}
