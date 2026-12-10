import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sora e Manrope vêm dentro da app (`assets/google_fonts/`): o primeiro
/// arranque e o modo offline já mostram a marca, sem trocar de fonte a
/// meio (FOUT), e os testes não vão à rede.
///
/// Só os pesos usados pelo `AppTypography`; um peso novo exige juntar o
/// ficheiro (ver README).
abstract final class AppFonts {
  static void configure() {
    GoogleFonts.config.allowRuntimeFetching = false;
    LicenseRegistry.addLicense(() async* {
      for (final family in const ['Sora', 'Manrope']) {
        final text =
            await rootBundle.loadString('assets/google_fonts/OFL-$family.txt');
        yield LicenseEntryWithLineBreaks([family], text);
      }
    });
  }
}
