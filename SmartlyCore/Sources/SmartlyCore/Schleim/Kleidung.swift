import Foundation

/// Was Slimely anziehen kann, wenn du einen Endgegner geschlagen hast. Gezeichnet in seiner Fläche von 200 × 200, Kopf oben bei 46.
public struct Kleidung: Identifiable, Hashable, Sendable {
    public enum Platz: String, Sendable { case hut, kleid }
    public let id: String, name: String, platz: Platz, code: String
    /// Station, die es hergibt
    public let station: String

    public static subscript(_ id: String?) -> Kleidung? { alle.first { $0.id == id } }

    public static let alle: [Kleidung] = [
        .init(id: "melone", name: "Melone", platz: .hut, code: "bZ3 48,54 52,14 78,-8 122,-8 148,14 152,54 100,42;pR0 49,38 100,26 151,38 152,54 100,42 48,54;bZ3 18,62 42,50 100,40 158,50 182,62 152,72 100,57 48,72;lS3 64,14 80,2", station: "boss:monopoly:0"),
        .init(id: "bauhelm", name: "Bauhelm", platz: .hut, code: "bO3 38,64 42,30 68,10 100,4 132,10 158,30 162,64 100,50;bO3 20,74 44,58 100,48 156,58 180,74 150,80 100,64 50,80;bO3 88,50 88,6 100,0 112,6 112,50;lW4 54,38 66,24", station: "boss:monopoly:1"),
        .init(id: "krawatte", name: "Krawatte", platz: .kleid, code: "pU3 90,150 110,150 107,158 116,184 100,194 84,184 93,158;lH3 89,172 112,164;lH3 90,182 114,174;pW3 58,136 100,150 82,164 52,146;pW3 142,136 100,150 118,164 148,146", station: "boss:monopoly:2"),
        .init(id: "strohhut", name: "Strohhut", platz: .hut, code: "bY3 48,54 56,14 100,4 144,14 152,54 100,42;pR0 50,40 100,28 150,40 152,54 100,42 48,54;bY3 0,66 32,52 100,42 168,52 200,66 160,78 100,61 40,78;lH2 20,64 60,58;lH2 140,58 180,64;lH2 74,20 82,10", station: "boss:catan:0"),
        .init(id: "suedwester", name: "Südwester", platz: .hut, code: "bH3 46,58 54,16 100,0 146,16 154,58 100,46;bH3 10,92 36,56 100,46 164,56 190,92 158,78 100,62 42,78;lO3 74,12 70,48;lO3 126,12 130,48;lW3 60,30 66,18", station: "boss:catan:1"),
        .init(id: "rettungsring", name: "Rettungsring", platz: .kleid, code: "lO20 22,142 48,154 100,161 152,154 178,142;lW16 58,157 72,159;lW16 128,159 142,157;lW15 26,144 34,149;lW15 166,149 174,144", station: "boss:catan:2"),
        .init(id: "blende", name: "Kartenschirm", platz: .hut, code: "bE3 38,76 100,58 162,76 162,64 100,46 38,64;bG3 36,76 100,58 164,76 184,98 132,88 100,84 68,88 16,98;aY0 48,78 84,68 80,76 44,88", station: "boss:poker:0"),
        .init(id: "cowboyhut", name: "Cowboyhut", platz: .hut, code: "bD3 50,54 54,8 78,-10 100,4 122,-10 146,8 150,54 100,42;pN0 51,38 100,26 149,38 150,54 100,42 50,54;bD3 0,48 24,62 62,50 100,42 138,50 176,62 200,48 180,80 100,63 20,80;dH2 100,34 6,6", station: "boss:poker:1"),
        .init(id: "goldkette", name: "Goldkette", platz: .kleid, code: "lH8 50,134 72,150 100,155 128,150 150,134;dH3 100,166 14,14;rR2 93,158 14,14", station: "boss:poker:2"),
        .init(id: "bauernkappe", name: "Bauernkappe", platz: .hut, code: "dC3 100,2 21,21;bC3 46,60 66,28 100,18 134,28 154,60 100,46;bC3 32,72 100,50 168,72 162,84 100,64 38,84;lW4 90,-6 96,-10", station: "boss:schach:0"),
        .init(id: "turmkrone", name: "Turmkrone", platz: .hut, code: "pS3 46,62 40,4 62,0 64,18 84,14 84,-6 116,-6 116,14 136,18 138,0 160,4 154,62 100,48;lZ2 45,38 100,28 155,38;lZ2 74,34 74,18;lZ2 126,34 126,18;lZ2 100,46 100,30", station: "boss:schach:1"),
        .init(id: "koenigsmantel", name: "Königsmantel", platz: .kleid, code: "bR3 28,116 54,140 48,174 2,174 6,146;bR3 172,116 146,140 152,174 198,174 194,146;lW13 42,132 70,147 100,151 130,147 158,132;dK0 56,140 3,3;dK0 80,149 3,3;dK0 120,149 3,3;dK0 144,140 3,3;dH3 100,154 9,9;dR2 100,154 4,4", station: "boss:schach:2"),
        .init(id: "baskenmuetze", name: "Baskenmütze", platz: .hut, code: "bI3 28,62 20,34 58,10 122,4 176,22 186,46 162,64 100,50;lI6 112,8 118,-8;lW3 46,32 66,20", station: "boss:dame:0"),
        .init(id: "blumenkranz", name: "Blumenkranz", platz: .hut, code: "lE8 34,80 66,58 100,52 134,58 166,80;dM2 40,72 10,10;dY1 40,72 4,4;dW2 64,58 10,10;dY1 64,58 4,4;dR2 88,51 10,10;dY1 88,51 4,4;dW2 113,51 10,10;dY1 113,51 4,4;dM2 137,58 10,10;dY1 137,58 4,4;dR2 160,72 10,10;dY1 160,72 4,4", station: "boss:dame:1"),
        .init(id: "schal", name: "Ringelschal", platz: .kleid, code: "bR3 124,148 144,144 154,180 132,184;lW5 132,164 148,161;lR15 44,132 70,147 100,152 130,147 156,132;lW5 66,140 62,151;lW5 90,145 88,157;lW5 114,145 116,157;lW5 136,139 142,150", station: "boss:dame:2"),
        .init(id: "muellermuetze", name: "Müllermütze", platz: .hut, code: "bW3 42,58 24,26 52,0 100,-8 148,0 176,26 158,58 100,46;bW3 38,60 100,44 162,60 162,76 100,60 38,76;lS3 60,10 66,40;lS3 100,0 100,36;lS3 140,10 134,40", station: "boss:muehle:0"),
        .init(id: "windradhut", name: "Windradhut", platz: .hut, code: "bT3 40,64 50,28 100,14 150,28 160,64 100,48;pR0 82,18 100,14 118,18 116,50 100,47 84,50;bT3 30,72 100,52 170,72 162,82 100,64 38,82;lZ4 100,16 100,-18;bR2 100,-18 92,-46 104,-54 112,-40;bY2 100,-18 128,-26 136,-14 122,-6;bB2 100,-18 108,10 96,18 88,4;bG2 100,-18 72,-10 64,-22 78,-30;dH2 100,-18 5,5", station: "boss:muehle:1"),
        .init(id: "schuerze", name: "Schürze", platz: .kleid, code: "lW6 30,136 62,148;lW6 170,136 138,148;pW3 60,142 100,150 140,142 148,176 52,176;rS2 82,156 36,16;lS2 100,156 100,172", station: "boss:muehle:2"),
        .init(id: "bommelmuetze", name: "Bommelmütze", platz: .hut, code: "bB3 40,62 48,20 100,4 152,20 160,62 100,48;lW6 52,34 100,20 148,34;dY3 100,-6 16,16;bY3 32,64 100,46 168,64 166,82 100,64 34,82;lH2 56,64 56,76;lH2 78,57 78,69;lH2 100,54 100,66;lH2 122,57 122,69;lH2 144,64 144,76", station: "boss:vier:0"),
        .init(id: "obsthut", name: "Obsthut", platz: .hut, code: "bE3 96,-8 116,-34 128,-20 112,-2;dR3 76,22 19,19;dG3 126,22 19,19;dO3 101,10 20,20;dI3 52,38 12,12;dI3 150,38 12,12;dY3 100,36 17,17;bN3 14,64 44,50 100,42 156,50 186,64 152,76 100,60 48,76;lW3 90,0 96,-4;lW3 66,14 72,10", station: "boss:vier:1"),
        .init(id: "apfelkette", name: "Apfelkette", platz: .kleid, code: "lE6 42,130 68,146 100,152 132,146 158,130;bG2 56,138 46,152 58,150;bG2 144,138 154,152 142,150;dR2 70,148 10,10;dY2 100,155 11,11;dR2 130,148 10,10;lD3 70,138 72,133;lD3 100,144 102,139;lD3 130,138 132,133", station: "boss:vier:2"),
        // Bosse der Decks im Playbook
        .init(id: "zylinder", name: "Zylinder", platz: .hut, code: "pI3 56,48 50,-34 150,-34 144,48 100,38;pH0 56,34 100,22 144,34 144,48 100,38 56,48;bI3 14,60 44,46 100,38 156,46 186,60 152,72 100,56 48,72;pY2 100,-16 105,-4 118,-4 108,4 112,16 100,9 88,16 92,4 82,-4 95,-4", station: "deck:persuasion"),
        .init(id: "monokel", name: "Monokel", platz: .kleid, code: "oH5 132,110 22,21;lH3 152,120 164,146 154,168;aW0 122,100 130,96 126,110;lH5 118,82 134,78 150,84", station: "deck:negotiation"),
        .init(id: "fedora", name: "Fedora", platz: .hut, code: "bZ3 46,54 48,12 74,-12 100,2 126,-12 152,12 154,54 100,42;pK0 47,36 100,24 153,36 154,54 100,42 46,54;bZ3 8,70 40,52 100,42 160,52 192,70 156,76 100,60 44,76;lS3 62,10 74,0", station: "deck:tricks"),
        .init(id: "peruecke", name: "Richterperücke", platz: .hut, code: "bC3 34,104 26,66 44,24 100,2 156,24 174,66 166,104 148,108 142,74 100,58 58,74 52,108;dC3 30,96 15,11;dC3 170,96 15,11;dC3 28,76 15,11;dC3 172,76 15,11;lS3 62,34 72,56;lS3 86,22 90,48;lS3 114,22 110,48;lS3 138,34 128,56", station: "deck:debate"),
        .init(id: "denkerbrille", name: "Denkerbrille", platz: .kleid, code: "oR6 68,112 23,22;oR6 132,112 23,22;lR6 91,108 100,104 109,108;lR5 45,106 34,100;lR5 155,106 166,100", station: "deck:biases"),
        .init(id: "idee", name: "Geistesblitz", platz: .hut, code: "lZ6 40,78 60,54 100,44 140,54 160,78;lZ4 100,44 100,20;bY3 100,-52 124,-34 124,-10 112,6 88,6 76,-10 76,-34;rZ2 88,4 24,16;lO3 92,2 96,-14 104,-14 108,2;lY4 60,-24 48,-28;lY4 140,-24 152,-28;lY4 66,-48 58,-56;lY4 134,-48 142,-56", station: "deck:models"),
        .init(id: "doktorhut", name: "Doktorhut", platz: .hut, code: "bU3 52,66 54,34 100,22 146,34 148,66 100,50;pU3 100,-20 192,12 100,46 8,12;lH4 100,12 166,20 170,54;pH2 162,52 178,52 182,78 160,78", station: "deck:hacks"),
        .init(id: "lorbeer", name: "Lorbeerkranz", platz: .hut, code: "lH5 34,96 34,66 60,40 86,34;lH5 166,96 166,66 140,40 114,34;bG2 34,96 16,84 22,70 38,82;bG2 34,76 18,60 28,48 42,62;bG2 44,58 34,38 48,32 56,48;bG2 62,44 58,22 72,20 76,38;bG2 82,36 86,14 98,18 94,36;bG2 166,96 184,84 178,70 162,82;bG2 166,76 182,60 172,48 158,62;bG2 156,58 166,38 152,32 144,48;bG2 138,44 142,22 128,20 124,38;bG2 118,36 114,14 102,18 106,36", station: "deck:war"),
    ]

    /// Pokal für ein Spiel, mit seinem Zeichen darauf
    public static func pokal(_ kasten: String) -> String {
        let zeichen: [String: String] = [
            "monopoly": "rR2 84,72 32,22;pD2 78,74 100,54 122,74", "catan": "pB2 100,52 122,64 122,88 100,100 78,88 78,64", "poker": "bR2 100,100 76,78 78,62 90,58 100,68 110,58 122,62 124,78",
            "schach": "pU2 80,98 84,70 78,56 90,56 90,64 96,64 96,56 104,56 104,64 110,64 110,56 122,56 116,70 120,98", "dame": "dD2 100,82 22,15;dN2 100,74 22,15", "muehle": "dU2 80,60 7,7;dU2 100,78 7,7;dU2 120,96 7,7;lU3 80,60 120,96", "vier": "dR2 88,66 9,9;dY2 112,66 9,9;dY2 88,90 9,9;dR2 112,90 9,9",
        ]
        return "oH8 48,70 18,24;oH8 152,70 18,24;bH3 50,36 100,30 150,36 144,92 120,124 80,124 56,92;pH3 92,120 108,120 114,150 86,150;rD3 62,148 76,26;rY2 78,154 44,12;lW5 64,48 66,82;" + (zeichen[kasten] ?? "")
    }
}
