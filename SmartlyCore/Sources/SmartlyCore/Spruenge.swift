import Foundation

public struct Nachbar: Hashable, Sendable {
    public let id: String
    public let satz: String
}

/// Alle Denksprünge als Netz. Findet Nachbarn und kürzeste Wege.
public struct Sprungnetz: Sendable {
    private let kanten: [String: [Nachbar]]

    public init(_ s: [Sprung]) {
        var k: [String: [Nachbar]] = [:]
        for x in s {
            k[x.a, default: []].append(.init(id: x.b, satz: x.satz))
            k[x.b, default: []].append(.init(id: x.a, satz: x.satz))
        }
        kanten = k
    }

    public func nachbarn(_ id: String) -> [Nachbar] { kanten[id] ?? [] }

    public func weg(von a: String, nach b: String) -> [String]? {
        if a == b { return [a] }
        var vor: [String: String] = [a: a]
        var reihe = [a]
        var i = 0
        while i < reihe.count {
            let x = reihe[i]
            i += 1
            for n in nachbarn(x) where vor[n.id] == nil {
                vor[n.id] = x
                if n.id == b {
                    var w = [b]
                    while w.last! != a { w.append(vor[w.last!]!) }
                    return w.reversed()
                }
                reihe.append(n.id)
            }
        }
        return nil
    }

    public func entfernungen(ab a: String) -> [String: Int] {
        var e = [a: 0]
        var reihe = [a]
        var i = 0
        while i < reihe.count {
            let x = reihe[i]
            i += 1
            for n in nachbarn(x) where e[n.id] == nil { e[n.id] = e[x]! + 1; reihe.append(n.id) }
        }
        return e
    }
}

/// Spiel: in möglichst wenigen Denksprüngen von einem Thema zum anderen.
public struct Sprungspiel: Hashable, Sendable {
    public let start: String
    public let ziel: String
    public let bester: Int
    public private(set) var weg: [String]
    public private(set) var spruenge = 0

    public init?(start: String, ziel: String, netz: Sprungnetz) {
        guard start != ziel, let w = netz.weg(von: start, nach: ziel) else { return nil }
        self.start = start
        self.ziel = ziel
        bester = w.count - 1
        weg = [start]
    }

    /// Zufällige Aufgabe, deren kürzester Weg drei bis fünf Sprünge braucht.
    public static func neu(_ i: Inhalte, zufall: inout some RandomNumberGenerator) -> Sprungspiel? {
        for t in i.themen.shuffled(using: &zufall) {
            let ziele = i.netz.entfernungen(ab: t.id).filter { (3...5).contains($0.value) }.keys.sorted()
            if let z = ziele.randomElement(using: &zufall) { return .init(start: t.id, ziel: z, netz: i.netz) }
        }
        return nil
    }

    public var geschafft: Bool { weg.last == ziel }

    public mutating func springe(zu id: String, netz: Sprungnetz) {
        guard !geschafft, netz.nachbarn(weg.last!).contains(where: { $0.id == id }) else { return }
        weg.append(id)
        spruenge += 1
    }

    /// Zurückgehen ist erlaubt, zählt aber weiter als gemachter Sprung.
    public mutating func zurueck() { if weg.count > 1, !geschafft { weg.removeLast() } }
}
