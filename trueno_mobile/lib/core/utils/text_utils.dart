/// Normaliza texto quitando acentos/diacríticos y pasando a minúsculas.
/// Permite búsquedas tolerantes a autocorrector (ej: "valvula" == "válvula").
String normalizarTexto(String input) {
  const conAcento = 'áéíóúüñàèìòùâêîôûäëïöÁÉÍÓÚÜÑÀÈÌÒÙÂÊÎÔÛÄËÏÖ';
  const sinAcento = 'aeiouunaeiouaeiouaeioAEIOUUNAEIOUAEIOUAEIO';
  final buffer = StringBuffer();
  for (final rune in input.trim().toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    final idx = conAcento.indexOf(ch);
    buffer.write(idx >= 0 ? sinAcento[idx].toLowerCase() : ch);
  }
  return buffer.toString();
}

/// Retorna true si todos los tokens de [query] aparecen en [target] sin importar acentos.
bool coincideSinAcentos(String target, String query) {
  final q = normalizarTexto(query);
  if (q.isEmpty) return true;
  final t = normalizarTexto(target);
  return q.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).every(t.contains);
}
