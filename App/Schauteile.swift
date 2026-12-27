import OSLog
import RealityKit
import SmartlyCore
import SwiftUI

struct EuropaAnsicht: View {
    let karte: Europakarte
    let faerbung: Faerbung
    let hervorheben: Set<String>
    var zeigtNamen = true
    var getippt: ((Double, Double) -> Void)?
    @State private var auswahl: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Canvas { ctx, groesse in
                let f = groesse.width / karte.breite
                for l in karte.laender {
                    var p = Path()
                    for ring in l.flaechen { p.addLines(ring.map { CGPoint(x: $0[0] * f, y: $0[1] * f) }); p.closeSubpath() }
                    let farbe = hervorheben.contains(l.id) ? Farbe.orange : l.gehoert(zu: faerbung) ? Farbe.slimely : Farbe.linie
                    ctx.fill(p, with: .color(farbe), style: .init(eoFill: true))
                    ctx.stroke(p, with: .color(auswahl == l.id && zeigtNamen ? Farbe.text : .white), lineWidth: auswahl == l.id && zeigtNamen ? 2 : 0.8)
                }
            }
            .aspectRatio(karte.breite / karte.hoehe, contentMode: .fit)
            .overlay {
                GeometryReader { g in
                    Color.clear.contentShape(.rect).onTapGesture { ort in
                        let f = karte.breite / g.size.width
                        let (x, y) = (ort.x * f, ort.y * f)
                        auswahl = karte.land(x: x, y: y)?.id
                        getippt?(x, y)
                    }
                }
            }
            .accessibilityLabel("Europakarte")
            .accessibilityValue(karte.laender.filter { hervorheben.contains($0.id) || $0.gehoert(zu: faerbung) }.map(\.name).joined(separator: ", "))
            if zeigtNamen {
                Text(auswahl.flatMap { karte.land($0)?.name } ?? "Tipp auf ein Land")
                    .font(.saira(.subheadline, fett: true)).foregroundStyle(auswahl == nil ? Farbe.leise : Farbe.text)
            }
        }
    }
}

/// Drehbarer Viertakter. Die Bewegung rechnet Motorstellung in SmartlyCore aus.
struct MotorAnsicht: View {
    let start: Double
    let startTeil: String
    let namen: [String: String]
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var winkel = 0.0
    @State private var laeuft = false
    @State private var teil: String?
    @State private var motor = MotorModell()

    var body: some View {
        VStack(spacing: 12) {
            RealityView { inhalt in
                inhalt.camera = .virtual
                if let wurzel = await motor.laden() {
                    inhalt.add(wurzel)
                    let licht = DirectionalLight()
                    licht.light.intensity = 2_500
                    licht.look(at: .zero, from: [0.4, 0.9, 1], relativeTo: nil)
                    inhalt.add(licht)
                    motor.stelle(.init(winkel: start))
                }
            } placeholder: { ProgressView() }
            .realityViewCameraControls(.orbit)
            .gesture(SpatialTapGesture().targetedToAnyEntity().onEnded { teil = name($0.entity.name) })
            .frame(height: 340)
            .accessibilityLabel("Drehbares 3D-Modell eines Viertaktmotors, \(Motorstellung(winkel: winkel).takt.name)")
            Text(teil ?? namen[startTeil] ?? "").font(.saira(.subheadline, fett: true))
                .padding(.horizontal, 14).padding(.vertical, 6).background(Farbe.flaeche, in: .capsule)
            HStack(spacing: 14) {
                Button { laeuft.toggle() } label: {
                    Image(systemName: laeuft ? "pause.fill" : "play.fill").frame(width: 48, height: 48)
                        .foregroundStyle(Farbe.grund).background(Farbe.text, in: .circle)
                }
                .accessibilityLabel(laeuft ? "Anhalten" : "Abspielen")
                Slider(value: $winkel, in: 0...719) { _ in laeuft = false }.tint(Farbe.text).accessibilityLabel("Kurbelwinkel")
            }
            Text(Motorstellung(winkel: winkel).takt.name).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
        }
        .onAppear { winkel = start }
        .onChange(of: winkel) { motor.stelle(.init(winkel: winkel)) }
        .task(id: laeuft) {
            guard laeuft else { return }
            let schritt = ruhig ? 1.0 : 3.0
            while !Task.isCancelled {
                winkel = (winkel + schritt).truncatingRemainder(dividingBy: 720)
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    /// „Kuehlrippe_03“ im Modell heißt „Kühlrippe“ in motor-teile.json.
    private func name(_ roh: String) -> String? {
        namen[roh] ?? roh.lastIndex(of: "_").flatMap { namen[String(roh[..<$0])] }
    }
}

@MainActor
final class MotorModell {
    private var teile: [String: Entity] = [:]
    /// Falls RealityKit die Einheiten beim Laden umrechnet, gleicht dieser Faktor das aus (Kolben ruht im Modell bei 4,2).
    private var faktor: Float = 1

    func laden() async -> Entity? {
        guard let e = try? await Entity(named: "Viertakt", in: .main) else { return nil }
        for n in ["Kurbelwelle", "Kolben", "Pleuel", "EinlassVentil", "AuslassVentil", "EinlassNocken", "AuslassNocken", "EinlassFeder", "AuslassFeder"] {
            teile[n] = e.findEntity(named: n)
        }
        if let y = teile["Kolben"]?.position.y, y > 0 { faktor = y / 4.2 }
        e.generateCollisionShapes(recursive: true)
        beidseitig(e)
        let wurzel = Entity()
        wurzel.addChild(e)
        let b = e.visualBounds(relativeTo: wurzel)
        e.position -= b.center
        wurzel.scale = .init(repeating: 1.7 / max(b.extents.y, 0.001))
        return wurzel
    }

    private func beidseitig(_ e: Entity) {
        e.components.set(InputTargetComponent())
        if var m = e.components[ModelComponent.self] {
            m.materials = m.materials.map { mat in
                guard var p = mat as? PhysicallyBasedMaterial else { return mat }
                p.faceCulling = .none
                return p
            }
            e.components.set(m)
        }
        e.children.forEach(beidseitig)
    }

    func stelle(_ m: Motorstellung) {
        func drehe(_ n: String, _ w: Double) { teile[n]?.orientation = simd_quatf(angle: Float(w), axis: [0, 0, 1]) }
        teile["Kolben"]?.position.y = Float(m.kolbenY) * faktor
        teile["Pleuel"]?.position = [Float(m.hubzapfen.x) * faktor, Float(m.hubzapfen.y) * faktor, 0]
        drehe("Pleuel", m.pleuelDrehung)
        drehe("Kurbelwelle", m.kurbelDrehung)
        drehe("EinlassNocken", m.einlassNocken)
        drehe("AuslassNocken", m.auslassNocken)
        for (seite, hub) in [("Einlass", m.einlassHub), ("Auslass", m.auslassHub)] {
            teile[seite + "Ventil"]?.position.y = Float(5.37 - hub) * faktor
            teile[seite + "Feder"]?.scale.y = Float(m.federStauchung(hub: hub))
        }
    }
}

/// Autos zum Drehen und Umlackieren. Gibt es mehrere Generationen, wählt man oben.
struct AutoAnsicht: View {
    let namen: [String]
    @Environment(\.inhalte) private var inhalte
    @State private var nr = 0
    @State private var lack: Int?
    @State private var auto = AutoModell()
    @State private var bereit = false
    @Environment(Nachladen.self) private var nach

    private static let lacke: [(name: String, farbe: UIColor)] = [
        ("Weiß", UIColor(white: 0.93, alpha: 1)), ("Schwarz", UIColor(white: 0.03, alpha: 1)),
        ("Rot", UIColor(red: 0.62, green: 0.05, blue: 0.08, alpha: 1)), ("Blau", UIColor(red: 0.06, green: 0.18, blue: 0.42, alpha: 1)),
        ("Grün", UIColor(red: 0.09, green: 0.24, blue: 0.18, alpha: 1)),
    ]

    var body: some View {
        VStack(spacing: 8) {
            if namen.count > 1 {
                Picker("Generation", selection: $nr) { ForEach(namen.indices, id: \.self) { Text(namen[$0]).tag($0) } }.pickerStyle(.segmented)
            }
            if nach.fehlend.contains(where: { $0.name == "Wissen/\(namen[nr]).usdz" }) {
                VStack(spacing: 8) { ProgressView(); Text("Das 3D-Modell lädt noch, im WLAN geht es von allein.").font(.saira(.footnote)).foregroundStyle(Farbe.leise) }
                    .frame(maxWidth: .infinity, minHeight: 120).background(Farbe.flaeche, in: .rect(cornerRadius: 20))
                    .task(id: nr) { await nach.vorziehen("Wissen/\(namen[nr]).usdz") }
            } else { modell }
            if namen.count > 1 || !namen[nr].hasPrefix("m") { Text(inhalte.modelle[namen[nr]]?.titel ?? namen[nr]).font(.saira(.subheadline, fett: true)) }
            if !(inhalte.modelle[namen[nr]]?.lack ?? []).isEmpty { farbwahl }
        }
    }

    private var modell: some View {
            RealityView { inhalt in
                bereit = false
                inhalt.camera = .virtual
                if let wurzel = await auto.laden(namen[nr], teile: inhalte.modelle[namen[nr]]?.lack ?? [], neigung: inhalte.modelle[namen[nr]]?.neigung) {
                    inhalt.add(wurzel)
                    for (staerke, ort) in [(Float(3_000), SIMD3<Float>(0.6, 1, 0.8)), (1_200, [-0.8, 0.5, -0.4])] {
                        let licht = DirectionalLight()
                        licht.light.intensity = staerke
                        licht.look(at: .zero, from: ort, relativeTo: nil)
                        inhalt.add(licht)
                    }
                    auto.lackiere(lack.map { Self.lacke[$0].farbe })
                }
                bereit = true
            } placeholder: { ProgressView() }
            .realityViewCameraControls(.orbit)
            .id(nr)
            .frame(height: 280)
            .overlay { if !bereit { ProgressView() } }
            .background(namen[nr].hasPrefix("m") ? Farbe.flaeche : .white, in: .rect(cornerRadius: 20))
            .accessibilityLabel("Drehbares 3D-Modell: \(inhalte.modelle[namen[nr]]?.titel ?? namen[nr])")
    }

    private var farbwahl: some View {
            HStack(spacing: 4) {
                Button("Original") { lack = nil }.font(.saira(.footnote, fett: lack == nil)).frame(minHeight: 44)
                ForEach(Self.lacke.indices, id: \.self) { i in
                    Button { lack = i } label: {
                        Circle().fill(Color(uiColor: Self.lacke[i].farbe)).overlay { Circle().stroke(Farbe.linie) }.frame(width: 28, height: 28)
                            .padding(4).overlay { Circle().stroke(lack == i ? Farbe.text : .clear, lineWidth: 2) }
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(Self.lacke[i].name).accessibilityAddTraits(lack == i ? .isSelected : [])
                }
            }
    }
}

@MainActor
final class AutoModell {
    private static let protokoll = Logger(subsystem: "app.smartly.lernen", category: "Modelle")
    private var flaechen: [(teil: ModelEntity, original: [any RealityKit.Material])] = []

    func laden(_ name: String, teile: [String], neigung: Float? = nil) async -> Entity? {
        let start = Date()
        let e: Entity
        do {
            // Große Modelle liegen beim Archiv, die ersten vier direkt in der App.
            if name.hasPrefix("m"), let url = Nachladen.ort("Wissen/\(name).usdz") { e = try await Entity(contentsOf: url) } else { e = try await Entity(named: name, in: .main) }
        } catch { Self.protokoll.error("\(name) lädt nicht: \(error)"); return nil }
        Self.protokoll.notice("\(name) geladen in \(Date().timeIntervalSince(start), format: .fixed(precision: 1)) s")
        flaechen = []
        for t in teile { if let x = e.findEntity(named: t) { sammle(x) } }
        let wurzel = Entity()
        wurzel.addChild(e)
        let b = e.visualBounds(relativeTo: wurzel)
        e.position -= b.center
        wurzel.scale = .init(repeating: (name.hasPrefix("m") ? 2.1 : 2.4) / max(b.extents.x, b.extents.y, b.extents.z, 0.001))
        // Leicht schräg von vorne, wie auf einem Katalogfoto
        wurzel.orientation = simd_quatf(angle: neigung ?? 0.16, axis: [1, 0, 0]) * simd_quatf(angle: -0.65, axis: [0, 1, 0])
        return wurzel
    }

    private func sammle(_ e: Entity) {
        if let m = e as? ModelEntity, let k = m.model { flaechen.append((m, k.materials)) }
        e.children.forEach(sammle)
    }

    func lackiere(_ farbe: UIColor?) {
        for f in flaechen {
            f.teil.model?.materials = farbe.map { neu in
                f.original.map { alt in
                    var m = (alt as? PhysicallyBasedMaterial) ?? PhysicallyBasedMaterial()
                    m.baseColor = .init(tint: neu)
                    return m
                }
            } ?? f.original
        }
    }
}
