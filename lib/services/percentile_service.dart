// Servizio per calcolare i percentili di crescita secondo le curve OMS
// Basato sulle tabelle di crescita WHO per bambini 0-18 anni

enum Sesso { maschio, femmina, neutro }

enum PercentileType { peso, altezza }

class PercentileService {
  // Tabelle semplificate dei percentili OMS per peso (kg) per età (mesi)
  // P3, P15, P50, P85, P97 per maschi
  static const Map<int, List<double>> _pesoMaschi = {
    0: [2.5, 3.0, 3.3, 3.9, 4.3],
    3: [5.0, 5.7, 6.4, 7.2, 8.0],
    6: [6.4, 7.3, 7.9, 8.8, 9.8],
    12: [7.7, 8.8, 9.6, 10.8, 12.0],
    24: [9.7, 11.3, 12.4, 14.3, 15.3],
    36: [11.3, 13.1, 14.3, 16.2, 17.8],
    48: [12.7, 14.8, 16.3, 18.8, 20.3],
    60: [14.1, 16.6, 18.3, 21.2, 23.2],
    72: [15.9, 18.8, 20.7, 24.1, 26.5],
    84: [17.6, 21.0, 23.3, 27.4, 30.3],
    96: [19.5, 23.5, 26.0, 30.9, 34.5],
    108: [21.7, 26.3, 29.3, 35.0, 39.3],
    120: [24.3, 29.9, 33.4, 40.5, 45.9],
    132: [27.6, 34.4, 38.8, 47.6, 54.4],
    144: [31.9, 40.3, 45.8, 56.6, 65.0],
    156: [37.3, 47.0, 53.5, 66.0, 75.6],
    168: [43.3, 53.5, 60.8, 73.9, 83.9],
    180: [48.8, 58.6, 66.5, 79.7, 89.5],
    192: [53.0, 62.1, 70.3, 83.5, 93.4],
    204: [56.3, 64.4, 72.8, 85.8, 95.8],
    216: [58.5, 65.9, 74.4, 87.2, 97.2],
  };

  // Tabelle semplificate dei percentili OMS per peso (kg) per età (mesi) - femmine
  static const Map<int, List<double>> _pesoFemmine = {
    0: [2.4, 2.8, 3.2, 3.7, 4.2],
    3: [4.5, 5.4, 5.8, 6.6, 7.5],
    6: [5.7, 6.7, 7.3, 8.2, 9.3],
    12: [7.0, 8.2, 8.9, 10.2, 11.3],
    24: [9.0, 10.5, 11.5, 13.0, 14.8],
    36: [10.8, 12.5, 13.9, 15.8, 17.7],
    48: [12.3, 14.4, 16.0, 18.5, 20.6],
    60: [13.7, 16.2, 18.2, 21.2, 23.7],
    72: [15.3, 18.3, 20.6, 24.2, 27.2],
    84: [16.9, 20.4, 23.1, 27.4, 30.9],
    96: [18.7, 22.8, 25.9, 31.0, 35.2],
    108: [20.7, 25.6, 29.2, 35.3, 40.3],
    120: [23.1, 28.9, 33.0, 40.3, 46.6],
    132: [26.0, 32.8, 37.6, 46.2, 53.9],
    144: [29.6, 37.2, 42.7, 52.6, 61.4],
    156: [33.9, 42.0, 48.1, 58.9, 68.4],
    168: [38.5, 46.6, 53.0, 64.0, 73.9],
    180: [43.4, 50.6, 57.1, 68.0, 77.8],
    192: [47.4, 53.9, 60.3, 71.0, 80.7],
    204: [50.6, 56.4, 62.7, 73.3, 83.0],
    216: [52.9, 58.2, 64.4, 75.0, 84.6],
  };

  // Tabelle semplificate dei percentili OMS per altezza (cm) per età (mesi) - maschi
  static const Map<int, List<double>> _altezzaMaschi = {
    0: [46.3, 48.0, 49.9, 51.8, 53.4],
    3: [57.6, 59.7, 61.4, 63.2, 65.3],
    6: [63.6, 65.9, 67.6, 69.4, 71.6],
    12: [71.3, 73.9, 75.7, 77.6, 80.2],
    24: [82.5, 85.6, 87.8, 90.0, 93.0],
    36: [89.0, 92.4, 95.1, 97.7, 101.2],
    48: [96.1, 99.9, 102.9, 105.9, 109.9],
    60: [102.0, 106.4, 109.9, 113.4, 117.7],
    72: [107.7, 112.5, 116.4, 120.2, 125.0],
    84: [113.0, 118.3, 122.6, 126.9, 132.2],
    96: [118.1, 123.9, 128.6, 133.3, 139.1],
    108: [123.0, 129.4, 134.5, 139.7, 146.0],
    120: [127.8, 134.9, 140.5, 146.2, 153.0],
    132: [132.8, 140.6, 146.7, 153.0, 160.4],
    144: [138.4, 147.0, 153.6, 160.4, 168.6],
    156: [145.2, 154.6, 161.4, 168.5, 177.0],
    168: [152.6, 162.4, 169.0, 176.0, 184.4],
    180: [159.8, 169.0, 175.3, 181.7, 189.3],
    192: [165.3, 173.4, 179.5, 185.4, 192.0],
    204: [168.7, 176.3, 182.2, 187.6, 193.6],
    216: [170.7, 178.0, 183.9, 189.2, 194.8],
  };

  // Tabelle semplificate dei percentili OMS per altezza (cm) per età (mesi) - femmine
  static const Map<int, List<double>> _altezzaFemmine = {
    0: [45.6, 47.2, 49.1, 51.0, 52.7],
    3: [56.2, 58.4, 60.1, 61.8, 63.8],
    6: [61.7, 64.1, 65.7, 67.4, 69.8],
    12: [69.2, 71.9, 73.7, 75.5, 78.0],
    24: [80.0, 83.2, 85.5, 87.8, 90.8],
    36: [87.4, 91.1, 94.1, 97.1, 100.7],
    48: [94.4, 98.4, 101.6, 104.9, 109.2],
    60: [99.9, 104.7, 108.4, 112.2, 116.9],
    72: [105.8, 110.9, 115.0, 119.1, 124.3],
    84: [111.2, 116.8, 121.3, 125.8, 131.5],
    96: [116.4, 122.6, 127.5, 132.5, 138.7],
    108: [121.4, 128.3, 133.7, 139.2, 146.0],
    120: [126.5, 134.2, 140.2, 146.4, 153.7],
    132: [131.9, 140.4, 147.1, 153.9, 161.7],
    144: [137.6, 146.8, 154.1, 161.2, 169.3],
    156: [143.4, 152.8, 160.0, 167.1, 175.2],
    168: [148.7, 157.8, 164.6, 171.3, 179.0],
    180: [152.7, 161.3, 167.7, 173.9, 181.0],
    192: [155.3, 163.7, 169.8, 175.6, 182.2],
    204: [156.7, 165.0, 171.0, 176.5, 182.9],
    216: [157.4, 165.6, 171.7, 177.1, 183.3],
  };

  /// Calcola il percentile approssimativo per un valore dato
  /// Restituisce null se i dati non sono disponibili
  static double? calcolaPercentile({
    required int etaMesi,
    required double valore,
    required PercentileType tipo,
    Sesso sesso = Sesso.neutro,
  }) {
    // Se età > 18 anni (216 mesi), non calcoliamo percentili
    if (etaMesi > 216 || etaMesi < 0) {
      return null;
    }

    // Se sesso è neutro, usa la media tra maschio e femmina
    if (sesso == Sesso.neutro) {
      final percentileMaschio = calcolaPercentile(
        etaMesi: etaMesi,
        valore: valore,
        tipo: tipo,
        sesso: Sesso.maschio,
      );
      final percentileFemmina = calcolaPercentile(
        etaMesi: etaMesi,
        valore: valore,
        tipo: tipo,
        sesso: Sesso.femmina,
      );
      
      if (percentileMaschio == null || percentileFemmina == null) {
        return null;
      }
      return (percentileMaschio + percentileFemmina) / 2;
    }

    // Seleziona la tabella appropriata
    Map<int, List<double>> tabella;
    if (tipo == PercentileType.peso) {
      tabella = sesso == Sesso.maschio ? _pesoMaschi : _pesoFemmine;
    } else {
      tabella = sesso == Sesso.maschio ? _altezzaMaschi : _altezzaFemmine;
    }

    // Trova l'età più vicina nella tabella
    int etaVicina = _trovaEtaVicina(etaMesi, tabella.keys.toList());
    List<double>? percentili = tabella[etaVicina];

    if (percentili == null || percentili.length != 5) {
      return null;
    }

    // P3, P15, P50, P85, P97
    final p3 = percentili[0];
    final p15 = percentili[1];
    final p50 = percentili[2];
    final p85 = percentili[3];
    final p97 = percentili[4];

    // Interpolazione lineare per stimare il percentile
    if (valore <= p3) {
      // Sotto il 3° percentile
      return ((valore / p3) * 3).clamp(0, 3);
    } else if (valore <= p15) {
      // Tra 3° e 15°
      return 3 + ((valore - p3) / (p15 - p3)) * 12;
    } else if (valore <= p50) {
      // Tra 15° e 50°
      return 15 + ((valore - p15) / (p50 - p15)) * 35;
    } else if (valore <= p85) {
      // Tra 50° e 85°
      return 50 + ((valore - p50) / (p85 - p50)) * 35;
    } else if (valore <= p97) {
      // Tra 85° e 97°
      return 85 + ((valore - p85) / (p97 - p85)) * 12;
    } else {
      // Sopra il 97° percentile
      return (97 + ((valore - p97) / p97) * 3).clamp(97, 100);
    }
  }

  /// Trova l'età più vicina disponibile nella tabella
  static int _trovaEtaVicina(int etaMesi, List<int> etaDisponibili) {
    if (etaDisponibili.isEmpty) return 0;

    etaDisponibili.sort();

    // Se l'età è esattamente disponibile, ritornala
    if (etaDisponibili.contains(etaMesi)) {
      return etaMesi;
    }

    // Trova l'età più vicina
    int etaVicina = etaDisponibili[0];
    int differenzaMinima = (etaMesi - etaVicina).abs();

    for (int eta in etaDisponibili) {
      int differenza = (etaMesi - eta).abs();
      if (differenza < differenzaMinima) {
        differenzaMinima = differenza;
        etaVicina = eta;
      }
    }

    return etaVicina;
  }

  /// Fornisce una descrizione testuale del percentile
  static String descrizionePercentile(double percentile) {
    if (percentile < 3) {
      return 'Molto al di sotto della media';
    } else if (percentile < 15) {
      return 'Sotto la media';
    } else if (percentile < 85) {
      return 'Nella media';
    } else if (percentile < 97) {
      return 'Sopra la media';
    } else {
      return 'Molto sopra la media';
    }
  }
}
