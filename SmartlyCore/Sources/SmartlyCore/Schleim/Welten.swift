import Foundation

/// Die kleine Welt eines Spiels: Boden je Stufe und was am Weg steht. Zeichnungen auf 200 × 200, sie stehen unten bei 190.
public struct Spielwelt: Sendable {
    public struct Boden: Sendable { public let hell: UInt32, dunkel: UInt32 }
    public let boeden: [Boden], dinge: [[String]], stufen: [String]

    public static subscript(_ kasten: String) -> Spielwelt { alle[kasten] ?? alle["vier"]! }

    private static func b(_ h: UInt32, _ d: UInt32) -> Boden { .init(hell: h, dunkel: d) }
    private static let haus = "rD3 128,42 18,40;rC3 40,96 120,94;pR3 22,102 100,38 178,102;rD3 88,138 26,52;rL2 52,116 24,24;rL2 126,116 24,24;dH2 108,166 2,2"
    private static let reihe = "rT3 10,74 58,116;pD3 4,78 39,42 74,78;rY3 70,52 60,138;pR3 64,56 100,18 136,56;rM3 132,82 58,108;pD3 126,86 161,54 196,86;rL2 26,92 24,22;rL2 88,72 24,22;rL2 88,106 24,22;rL2 148,100 24,20;rD2 30,146 18,44;rD2 90,146 20,44;rD2 152,146 18,44"
    private static let laterne = "rZ2 94,60 12,126;pY3 80,28 120,28 113,62 87,62;pZ3 74,30 100,12 126,30;rZ2 80,184 40,8"
    private static let baum = "rD3 88,120 24,70;bG3 100,6 148,32 166,84 134,128 66,128 34,84 52,32;aE0 60,96 90,112 140,100 128,122 70,122;aY0 62,46 84,28 90,40 70,58"
    private static let hotel = "rI3 48,10 104,180;rR3 40,4 120,16;rY2 62,34 20,18;rL2 90,34 20,18;rY2 118,34 20,18;rL2 62,64 20,18;rY2 90,64 20,18;rL2 118,64 20,18;rY2 62,94 20,18;rL2 90,94 20,18;rY2 118,94 20,18;rL2 62,124 20,18;rY2 118,124 20,18;rD3 86,146 28,44"
    private static let kran = "rY3 54,22 14,168;lO3 56,60 66,40;lO3 56,100 66,80;lO3 56,140 66,120;rY3 14,28 176,12;pY3 48,28 61,6 74,28;rZ3 16,38 24,20;lZ3 160,40 160,92;rN3 140,92 40,26;lD2 140,105 180,105;rZ3 38,182 46,8"
    private static let turm = "lD6 62,190 76,92;lD6 138,190 124,92;lD4 68,150 132,150;lD4 70,150 126,104;rS3 54,46 92,56;pR3 46,50 100,10 154,50;lZ2 54,64 146,64;lZ2 54,84 146,84"
    private static let schaf = "rK2 66,146 9,34;rK2 122,146 9,34;bW3 40,120 44,92 66,86 84,74 108,80 130,76 148,92 156,116 144,140 116,148 92,144 66,150 46,142;dK3 158,104 17,20;dW0 164,98 4,5;dK0 165,99 2,2"
    private static let korn = "lH4 60,190 52,90;lH4 82,190 80,74;lH4 104,190 106,68;lH4 126,190 132,78;lH4 146,190 156,96;bY2 52,54 60,72 52,96 44,72;bY2 80,38 89,56 80,82 71,56;bY2 107,32 116,50 107,76 98,50;bY2 133,42 142,60 133,86 124,60;bY2 158,62 166,78 157,102 149,78;rR2 58,146 90,10"
    private static let tannen = "rD3 60,150 14,40;pE3 20,154 67,46 114,154;pE3 32,116 67,26 102,116;rD3 134,160 12,30;pG3 100,162 140,80 180,162;pG3 110,130 140,62 170,130"
    private static let berg = "pZ3 0,190 72,44 104,96 136,56 200,190;pW2 50,90 72,44 92,78 80,90 70,80 62,94;pW2 118,82 136,56 156,96 144,92 134,82 126,92"
    private static let leuchtturm = "pW3 72,190 82,62 118,62 128,190;pR0 80,92 120,92 122,118 78,118;pR0 76,146 125,146 127,172 74,172;rY3 82,36 36,26;pR3 74,38 100,12 126,38;rZ2 74,60 52,8;aS0 40,190 100,178 160,190"
    private static let boot = "lD5 100,146 100,22;bW3 106,30 160,120 106,130;bC3 94,44 94,130 50,122;bD3 16,142 184,142 154,182 46,182;lN3 30,156 170,156;pR2 100,22 126,30 100,38"
    private static let grube = "bN3 10,184 30,134 78,116 130,120 176,142 192,184;bD0 44,176 62,146 104,138 146,150 160,176;rR3 60,92 40,22;rR3 104,96 40,22;rR3 82,70 40,22"
    private static let kartenhaus = "pW3 30,190 62,110 74,114 42,190;pR3 108,190 76,110 64,114 96,190;pW3 100,190 132,110 144,114 112,190;pR3 178,190 146,110 134,114 166,190;rR3 54,102 100,9;pW3 72,102 98,34 108,38 82,102;pB3 136,102 110,34 100,38 126,102"
    private static let chips = "dR3 100,176 60,18;lW6 52,172 70,184;lW6 130,184 148,172;dR3 100,160 60,18;dU3 100,144 60,18;lW6 52,140 70,152;lW6 130,152 148,140;dU3 100,128 60,18;dG3 100,112 60,18;lW6 52,108 70,120;lW6 130,120 148,108;dG3 100,96 60,18;dW0 100,94 30,8"
    private static let herzbaum = "rD3 92,120 18,70;bR3 100,142 30,78 24,38 54,16 100,44 146,16 176,38 170,78;lP4 44,56 58,34"
    private static let pikbaum = "rD3 92,132 18,58;bZ3 100,6 164,72 170,112 138,132 100,110 62,132 30,112 36,72;lS4 56,82 80,48"
    private static let wuerfelfels = "rW3 22,96 94,94;dK0 48,122 8,8;dK0 90,122 8,8;dK0 69,143 8,8;dK0 48,164 8,8;dK0 90,164 8,8;rR3 112,60 72,72;dW0 148,96 9,9"
    private static let schild = "rZ3 92,110 16,80;rK3 14,34 172,80;dY1 28,46 4,4;dY1 57,46 4,4;dY1 86,46 4,4;dY1 115,46 4,4;dY1 144,46 4,4;dY1 172,46 4,4;dY1 28,102 4,4;dY1 57,102 4,4;dY1 86,102 4,4;dY1 115,102 4,4;dY1 144,102 4,4;dY1 172,102 4,4;bR0 52,92 38,76 40,66 52,70 64,66 66,76;pR0 100,60 112,76 100,92 88,76;bW0 148,58 162,76 156,86 140,86 134,76"
    private static let burg = "rS3 60,64 80,126;pS3 50,66 50,30 66,30 66,44 86,44 86,30 114,30 114,44 134,44 134,30 150,30 150,66;bD3 80,190 80,146 100,130 120,146 120,190;rZ2 92,84 16,28;lZ2 64,100 80,100;lZ2 118,120 136,120;lZ2 64,150 76,150"
    private static let mauer = "pS3 4,190 4,104 24,104 24,118 48,118 48,104 72,104 72,118 96,118 96,104 120,104 120,118 144,118 144,104 168,104 168,118 196,118 196,190;lZ2 4,140 196,140;lZ2 4,164 196,164;lZ2 50,140 50,164;lZ2 110,140 110,164;lZ2 160,140 160,164;lZ2 80,118 80,140;lZ2 136,118 136,140"
    private static let springer = "rZ3 40,170 120,20;pZ3 54,170 66,152 134,152 146,170;bC3 70,154 78,112 52,118 40,100 66,60 78,28 92,44 124,52 146,92 138,154;dK0 80,72 5,5;lN4 112,50 132,86 130,132;lN3 48,104 58,108"
    private static let bauer = "rZ3 48,170 104,20;pW3 60,170 74,150 126,150 140,170;pW3 78,150 90,88 110,88 122,150;dW3 100,64 30,30;rW3 74,86 52,12;lS4 84,52 92,44"
    private static let fahne = "rD3 88,14 10,176;bR3 98,22 132,14 176,26 168,52 178,78 134,68 98,78;pH0 126,34 132,46 144,46 134,54 138,66 126,58 116,64 118,52 110,44 122,44;dH3 93,12 7,7"
    private static let stapel = "dD3 100,174 62,18;dN3 100,160 62,18;dD3 100,146 62,18;dN3 100,132 62,18;dD3 100,118 62,18;oD3 100,116 36,9"
    private static let stumpf = "bD3 36,190 46,168 48,116 152,116 154,168 168,190;dN3 100,116 52,17;oD3 100,116 34,10;oD3 100,116 16,5;bE3 146,120 178,100 184,116 160,128"
    private static let pilz = "bC3 84,190 88,130 112,130 118,190;bR3 24,128 40,72 100,48 160,72 176,128 100,140;dW0 64,96 11,9;dW0 104,76 12,9;dW0 140,104 11,9;dW0 98,114 9,7"
    private static let wegweiser = "rD3 92,30 16,160;pN3 30,46 130,46 150,62 130,78 30,78;pN3 170,94 74,94 54,110 74,126 170,126;lD3 48,62 108,62;lD3 90,110 150,110"
    private static let lagerfeuer = "lD12 40,184 150,164;lD12 160,184 50,164;bO3 100,60 140,120 128,162 72,162 60,120;aY0 100,100 120,136 112,160 88,160 80,136"
    private static let windmuehle = "pC3 58,190 72,84 128,84 142,190;pD3 64,88 100,46 136,88;rD3 88,146 24,44;rL2 92,110 16,18;pW3 96,80 74,8 92,2 104,76;pW3 104,80 176,58 182,76 108,88;pW3 104,86 126,158 108,164 96,90;pW3 96,86 24,108 18,90 92,78;dZ3 100,83 8,8"
    private static let saecke = "bN3 20,186 14,146 34,120 68,120 88,146 82,186;lD4 38,122 64,122;bN3 100,186 92,142 114,112 150,112 172,142 166,186;lD4 118,114 146,114;bC3 62,136 56,98 74,74 108,74 126,98 120,136;lD4 78,76 104,76;pW0 80,96 100,96 100,116 80,116"
    private static let zaun = "rN3 14,110 16,80;rN3 58,110 16,80;rN3 102,110 16,80;rN3 146,110 16,80;rN3 4,126 176,12;rN3 4,158 176,12"
    private static let gans = "lO5 88,166 86,186;lO5 112,166 114,186;bW3 40,132 60,110 108,108 140,116 178,100 166,142 130,168 80,168 50,154;bW3 44,140 38,88 44,52 62,44 74,56 66,80 72,116;pO3 44,60 18,68 46,74;dK0 54,60 4,4;lS3 90,130 140,132"
    private static let teich = "dT3 100,160 92,28;aL0 50,150 90,144 110,152 70,160;lE4 158,150 160,104;lE4 170,154 176,112;bD2 160,82 166,94 160,108 154,94;bD2 176,90 182,102 176,116 170,102;bG2 44,170 66,162 78,172 60,180"
    private static let apfelbaum = "rD3 86,122 28,68;bG3 100,4 156,30 178,82 144,128 56,128 22,82 44,30;aE0 50,96 90,116 150,96 134,122 66,122;dR2 62,60 11,11;dR2 104,38 11,11;dY2 138,66 11,11;dR2 92,88 11,11;dY2 60,98 11,11;dR2 142,98 11,11"
    private static let kisten = "rN3 24,120 90,70;lD3 24,142 114,142;lD3 24,166 114,166;dR2 44,114 13,13;dR2 70,110 13,13;dY2 94,114 13,13;rN3 112,140 74,50;lD3 112,164 186,164;dY2 130,134 12,12;dY2 154,132 12,12;dR2 172,136 11,11"
    private static let leiter = "lD8 60,190 92,14;lD8 140,190 108,14;lD6 68,158 132,158;lD6 74,122 126,122;lD6 80,88 120,88;lD6 86,54 114,54"
    private static let scheuche = "rD3 94,70 12,120;rD3 24,92 152,10;bB3 58,86 142,86 152,150 126,144 100,152 74,144 48,150;dN3 100,56 26,26;bH3 48,40 74,30 80,6 120,6 126,30 152,40 100,48;dK0 90,56 3,4;dK0 110,56 3,4;lK3 88,68 100,72 112,68;pR0 92,100 108,100 108,116 92,116"
    private static let kanne = "bT3 52,98 128,98 134,188 46,188;lT8 128,120 172,92;pT3 162,82 184,90 176,106 158,98;oT7 90,86 30,22;lW4 62,112 60,150"
    private static let bienen = "rN3 50,150 100,8;lD5 60,158 60,190;lD5 140,158 140,190;bY3 60,150 56,118 66,82 100,62 134,82 144,118 140,150;lH3 60,124 140,124;lH3 64,98 136,98;dK3 100,136 9,9;dY2 164,70 9,7;lK2 162,64 162,76;dY2 36,92 9,7;lK2 34,86 34,98"

    private static let alle: [String: Spielwelt] = [
        "monopoly": .init(boeden: [b(0xDDEBD2, 0x1D2A1F), b(0xE9E3D6, 0x2A2721), b(0xD8DEE9, 0x1C2230)], dinge: [[haus, baum, laterne, haus, baum], [reihe, kran, laterne, turm, haus], [hotel, reihe, hotel, laterne, kran]], stufen: ["Gartenstadt", "Baustelle", "Hochhäuser"]),
        "catan": .init(boeden: [b(0xF3E6C4, 0x2D2719), b(0xDCEAC8, 0x1F2A1A), b(0xDDE4EA, 0x1E242B)], dinge: [[boot, leuchtturm, schaf, korn, boot], [korn, tannen, schaf, grube, tannen], [berg, tannen, berg, leuchtturm, grube]], stufen: ["Strand", "Hügelland", "Gebirge"]),
        "poker": .init(boeden: [b(0xE3EEDF, 0x1B2A20), b(0xF2E0DE, 0x2E1D20), b(0xE2DDF0, 0x211D31)], dinge: [[herzbaum, kartenhaus, wuerfelfels, pikbaum, chips], [chips, herzbaum, kartenhaus, wuerfelfels, pikbaum], [schild, chips, pikbaum, schild, kartenhaus]], stufen: ["Kartenwiese", "Chiphügel", "Lichterstadt"]),
        "schach": .init(boeden: [b(0xE2ECD8, 0x1D281C), b(0xEAE6DC, 0x28251F), b(0xE0DDEA, 0x201E2B)], dinge: [[bauer, fahne, baum, bauer, mauer], [springer, mauer, fahne, burg, bauer], [burg, springer, burg, fahne, mauer]], stufen: ["Vor den Toren", "Burghof", "Thronsaal"]),
        "dame": .init(boeden: [b(0xE4EDD0, 0x1F2918), b(0xEDE3D1, 0x2A231A), b(0xD5E3DA, 0x18251F)], dinge: [[pilz, stumpf, wegweiser, tannen, pilz], [stapel, tannen, stumpf, lagerfeuer, wegweiser], [tannen, stapel, lagerfeuer, tannen, stumpf]], stufen: ["Waldrand", "Lichtung", "Tiefer Wald"]),
        "muehle": .init(boeden: [b(0xF4EBC8, 0x2C2818), b(0xDCEBCF, 0x1D291B), b(0xD6E8EC, 0x19262B)], dinge: [[korn, zaun, gans, saecke, korn], [windmuehle, saecke, zaun, gans, korn], [teich, windmuehle, gans, teich, saecke]], stufen: ["Kornfeld", "Mühlberg", "Am Bach"]),
        "vier": .init(boeden: [b(0xE1EDCB, 0x1E2A18), b(0xF3E7D0, 0x2C2619), b(0xDEE7F2, 0x1B2430)], dinge: [[apfelbaum, kanne, bienen, zaun, apfelbaum], [kisten, leiter, apfelbaum, scheuche, kisten], [scheuche, apfelbaum, bienen, kisten, leiter]], stufen: ["Obstgarten", "Erntezeit", "Früher Morgen"]),
    ]
    public static let kaesten = ["monopoly", "catan", "poker", "schach", "dame", "muehle", "vier"]
}
