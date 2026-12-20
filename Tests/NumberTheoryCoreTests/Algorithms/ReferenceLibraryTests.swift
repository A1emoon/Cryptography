import XCTest
@testable import NumberTheoryCore

final class ReferenceLibraryTests: XCTestCase {
    func testCourseSelectionMatchesTheUsersThirtySixItems() throws {
        let library = CourseLibrary.shared
        XCTAssertNil(library.error)
        let required = library.courseEntries(.theorem).sorted { ($0.courseOrder ?? 0) < ($1.courseOrder ?? 0) }
        let expected = ["egyptian-algebraic","binary-division-step","binary-division-algebraic","egyptian-bit","binary-division-bit","naive-modular-bit","doubling-bit","order-monotonic","order-prime-power","order-growth","order-crt","finite-field-cyclic","primitive-count","primitive-lift","two-power-bound","five-order","five-signs","maximal-order","residue-log-criterion","residue-criterion","parity-product","jacobi-two","jacobi-minus-one","extension-is-field","binomial-prime","frobenius-conjugate","cipolla","unity-roots","tonelli-residue-order","tonelli-nonresidue","root-gcd","rabin-probability","two-square-obstruction","two-square-neighbours","two-square-lift","two-square-four"]
        XCTAssertEqual(required.map(\.id), expected)
        XCTAssertEqual(required.compactMap(\.courseOrder), Array(1...36))
        XCTAssertEqual(library.courseEntries(.definition).count, 26)
        XCTAssertEqual(library.entries.filter { $0.kind == .theorem && $0.tier == .additional && $0.exam == nil }.count, 15)
        // General mathematical background is deliberately excluded from the course selection.
        for id in ["prime","group","lagrange","bezout","doubling-correct"] { XCTAssertEqual(library[id]?.tier, .support) }
        for e in required {
            XCTAssertFalse(e.sourceMarker?.isEmpty ?? true, e.id)
            XCTAssertGreaterThanOrEqual(e.proof.count, 3, e.id)
            XCTAssertGreaterThan(e.proof.reduce(0) { $0 + $1.text.count }, 400, e.id)
            XCTAssertTrue(e.sources.contains { $0.file == "N1" }, e.id)
            XCTAssertTrue(e.sources.contains { $0.file.hasPrefix("L") }, e.id)
        }
    }
    func testCatalogIntegrityAndSourcePages() throws {
        let library = CourseLibrary.shared
        XCTAssertNil(library.error)
        XCTAssertEqual(Set(library.entries.map(\.id)).count, library.entries.count)
        XCTAssertEqual(library.sources.filter { $0.role != "Контрольная работа 2" }.count, 43)
        XCTAssertEqual(Set(library.sources.map(\.id)).count, library.sources.count)
        XCTAssertEqual(library.sources.filter { $0.path.hasSuffix(".pdf") && $0.role != "Контрольная работа 2" }.reduce(0) { $0 + $1.pages }, 220)
        XCTAssertEqual(library.source("N1")?.pages, 142)
        XCTAssertFalse(library.source("N1")?.notice?.isEmpty ?? true)
        for entry in library.entries {
            XCTAssertFalse(entry.body.isEmpty, entry.id)
            XCTAssertFalse(entry.sources.isEmpty, entry.id)
            for source in entry.sources {
                let file = try XCTUnwrap(library.source(source.file), entry.id)
                XCTAssertTrue((1...file.pages).contains(source.page), entry.id)
            }
            for id in entry.related { XCTAssertNotNil(library[id], entry.id + "→" + id) }
            if entry.kind == .theorem { XCTAssertFalse(entry.proof.isEmpty, entry.id) }
        }
    }
    func testEveryTheoremHasItsOwnCopyableMathematicalProof() throws {
        let library = CourseLibrary.shared
        XCTAssertNil(library.error)
        XCTAssertEqual(library.version, 3)
        let theorems = library.entries.filter { $0.kind == .theorem }
        XCTAssertEqual(theorems.filter { $0.exam == nil || $0.isRequired || ["rabin-split"].contains($0.id) }.count, 87)
        for entry in theorems {
            let sheet = try XCTUnwrap(entry.writtenProof, entry.id)
            XCTAssertFalse(sheet.given.isEmpty, entry.id)
            XCTAssertFalse(sheet.claim.isEmpty, entry.id)
            XCTAssertGreaterThanOrEqual(sheet.lines.count, 4, entry.id)
            for row in sheet.given + sheet.claim + sheet.lines {
                XCTAssertFalse(row.isEmpty, entry.id)
                XCTAssertTrue(row.allSatisfy { !$0.a.isEmpty }, entry.id)
            }
            // The detailed explanation remains available independently of the written proof.
            XCTAssertFalse(entry.proof.isEmpty, entry.id)
        }
    }
    func testProofsPreserveTheLecturersNotation() throws {
        let library = CourseLibrary.shared
        func writing(_ id: String) throws -> String {
            let entry = try XCTUnwrap(library[id])
            let proof = try XCTUnwrap(entry.writtenProof)
            return (proof.given + proof.claim + proof.lines).flatMap { $0 }.map(\.a).joined(separator: " ")
        }
        for entry in library.entries where entry.kind == .theorem {
            let text = try writing(entry.id)
            for alias in ["gcd(","М(","ker ψ","im ψ","N(z)","v_{2}("] {
                XCTAssertFalse(text.contains(alias), entry.id + ": " + alias)
            }
        }
        XCTAssertTrue(try writing("order-crt").contains("НОК("))
        XCTAssertTrue(try writing("order-crt").contains("q_j^{k_j}"))
        XCTAssertTrue(try writing("extension-is-field").contains("GF(q^{2})"))
        XCTAssertTrue(try writing("extension-is-field").contains("ω^{2}=r"))
        XCTAssertTrue(try writing("binomial-prime").contains("C_q^t"))
        XCTAssertTrue(try writing("residue-log-criterion").contains("ind_g"))
        XCTAssertTrue(try writing("tonelli-residue-order").contains("n^{s′}r′"))
        XCTAssertTrue(try writing("rabin-probability").contains("g(t)"))
        XCTAssertTrue(try writing("two-square-lift").contains("2^{m+3}"))
        XCTAssertTrue(try writing("two-square-four").contains("x_{1}=x_{0}+2b"))
    }
    func testReferenceNotationAndComparisonModuli() throws {
        let library=CourseLibrary.shared
        let encoded=String(decoding:try JSONEncoder().encode(library),as:UTF8.self)
        XCTAssertNil(encoded.range(of:#"(?<!\w)[ДМ]\s*\("#,options:.regularExpression))
        XCTAssertTrue(library["integer-gcd"]!.body.contains("НОД(a,b)"))
        XCTAssertTrue(library["carmichael"]!.verbatimDefinition!.blocks[0].rows[1].value[0].a.contains("НОК("))
        XCTAssertTrue(library["order-course-properties"]!.formulas.flatMap{$0}.contains{$0.a.contains("d(L(m))")})
        func signs(_ row:[ReferenceAtom])->[String] { row.filter{$0.kind == "congruence"}.map(\.a) }
        for entry in library.entries {
            var formulas=entry.formulas+entry.proof.flatMap(\.formulas)
            if let proof=entry.writtenProof {formulas+=proof.given+proof.claim+proof.lines}
            if let definition=entry.verbatimDefinition {
                for block in definition.blocks {formulas+=[block.atoms,block.prefix]+block.rows.flatMap{[$0.value,$0.condition]}}
            }
            for row in formulas {
                for atom in row {
                    if atom.kind == "congruence" {XCTAssertFalse(atom.a.isEmpty,entry.id);XCTAssertNotEqual(atom.a,"?",entry.id)}
                    if atom.kind == "text" {XCTAssertFalse(atom.a.contains("≡") || atom.a.contains("≢"),entry.id)}
                }
            }
        }
        XCTAssertEqual(signs(library["power-coprime"]!.formulas[0]),["q−1","q"])
        XCTAssertEqual(signs(library["discrete-log"]!.formulas[0]),["m","P_{m}(a)"])
        XCTAssertEqual(signs(library["residue-log-criterion"]!.writtenProof!.lines[1]),["q−1"])
        XCTAssertEqual(signs(library["two-square-lift"]!.writtenProof!.lines[1]),["2^{m+3}","2"])
        XCTAssertEqual(signs(library["order-growth"]!.writtenProof!.lines[4]),["q^{n+2}"])
        XCTAssertEqual(signs(library["polynomial-modulus"]!.formulas[0]),["(M,p)"])
    }

    func testLectureRootRelationsAtTwoPowerModuli() {
        // Exhaustive independent check of the m+2/m+3 exponents in lecture 9.
        for m in 1...5 {
            let modulus = 1 << (m+2), next = 2*modulus, shift = 1 << (m+1)
            for a in stride(from:1,to:modulus,by:2) {
                let roots = (0..<modulus).filter { ($0*$0)%modulus == a }
                guard let x0 = roots.first else { continue }
                let expected = Set([x0, (modulus-x0)%modulus, (x0+shift)%modulus, (modulus-x0+shift)%modulus])
                XCTAssertEqual(Set(roots), expected, "m=\(m), a=\(a)")
                XCTAssertEqual(expected.count, 4)
                for x in roots {
                    let first = (x*x)%next == a
                    let y = x+shift
                    let second = (y*y)%next == a
                    XCTAssertNotEqual(first, second, "m=\(m), a=\(a), x=\(x)")
                }
            }
        }
    }
    func testSearchPreservesCoursePriorityAndHelperLinks() {
        let l = CourseLibrary.shared
        XCTAssertEqual(l.search("",kind:.theorem).first?.isArchived,false)
        XCTAssertEqual(l.search("",kind:.theorem).first(where: \.isArchived)?.id,"egyptian-algebraic")
        let results = l.search("порядок",kind:.theorem)
        XCTAssertTrue(results.contains { $0.isRequired })
        XCTAssertEqual(results.map { ($0.isArchived ? 3 : 0) + $0.tier.rank }, results.map { ($0.isArchived ? 3 : 0) + $0.tier.rank }.sorted())
        XCTAssertTrue(l.search("Тонелли",kind:.theorem).contains { $0.id == "tonelli" })
        XCTAssertTrue(l.search("Тонелли",kind:.theorem).contains { $0.id == "tonelli-nonresidue" })
        XCTAssertTrue(l.search("№32",kind:.theorem).contains { $0.id == "rabin-probability" })
        XCTAssertEqual(CourseLibrary.normalized("СОПРЯЖЁННЫЙ"), CourseLibrary.normalized("сопряженный"))
        XCTAssertTrue(l.search("не существующее слово 987654321",kind:.definition).isEmpty)
    }
    func testRabinProbabilityBoundWithTheRequiredLinearCheck() throws {
        // Independent finite enumeration checks the plus sign and the zero-shift cases.
        for q: UInt64 in [3,5,7,11,13,17,19] {
            let exponent=(q-1)/2
            for x in UInt64(1)..<q {
                for y in (x+1)..<q {
                    var success=0
                    for delta in UInt64(0)..<q {
                        let a=(x+delta)%q,b=(y+delta)%q
                        if a==0 || b==0 { success+=1;continue }
                        if try Mod64.power(a,exponent,q) != Mod64.power(b,exponent,q) { success+=1 }
                    }
                    XCTAssertGreaterThanOrEqual(2*success,Int(q+3),"q=\(q), roots=\(x),\(y)")
                }
            }
        }
    }
    func testExactFiniteBitCostSumsAndBoundaryCorrections() {
        for m in 2...100 {
            let lower=m+(1..<m).reduce(0) { $0+m+$1-1 }
            let upper=m+(1..<m).reduce(0) { $0+2*m+4*$1-3 }
            XCTAssertEqual(2*lower,3*m*m-3*m+2)
            XCTAssertEqual(upper,4*m*m-6*m+3)
            XCTAssertGreaterThanOrEqual(lower,m*m)
            XCTAssertLessThan(upper,4*m*m)
        }
        for k in 14...70 {
            for n in k...(2*k) {
                let count=n-k+1, alpha=Double(n)/Double(k)
                let lower=n+k+(0..<count).reduce(0) { $0+3*(n-$1)+k }
                let upper=lower+count*k
                let coefficient=1.5*alpha*alpha+alpha-2.5
                XCTAssertGreaterThan(Double(lower),coefficient*Double(k*k)-1e-8)
                XCTAssertLessThan(Double(upper),(coefficient+alpha)*Double(k*k)+1e-8)
            }
        }
    }
    func testRequiredDefinitionsUseIndependentLectureTranscriptions() throws {
        let library = CourseLibrary.shared
        for entry in library.courseEntries(.definition) {
            let definition = try XCTUnwrap(entry.verbatimDefinition, entry.id)
            XCTAssertFalse(definition.blocks.isEmpty, entry.id)
            XCTAssertFalse(definition.sources.isEmpty, entry.id)
            for location in definition.sources {
                let source = try XCTUnwrap(library.source(location.file))
                XCTAssertTrue((1...source.pages).contains(location.page), entry.id)
            }
            for block in definition.blocks {
                XCTAssertTrue(["text", "formula", "cases", "system", "set"].contains(block.kind), entry.id)
                if block.kind == "text" { XCTAssertFalse(block.text.isEmpty, entry.id) }
                if block.kind == "formula" { XCTAssertFalse(block.atoms.isEmpty, entry.id) }
                if block.kind == "cases" || block.kind == "system" {
                    XCTAssertFalse(block.rows.isEmpty, entry.id)
                    XCTAssertEqual(block.bracket, block.kind == "system" ? "brace" : "square", entry.id)
                }
            }
        }
        let legendre = try XCTUnwrap(library["legendre"]?.verbatimDefinition?.blocks.first)
        XCTAssertEqual(legendre.rows.count, 3)
        XCTAssertEqual(legendre.rows[1].condition.first?.a, "a ∈ R(2, ℤ_q), q ∣ a")
        XCTAssertEqual(legendre.bracket, "square")
        let carmichael = try XCTUnwrap(library["carmichael"]?.verbatimDefinition?.blocks.first)
        XCTAssertEqual(carmichael.rows.count, 2)
        XCTAssertTrue(carmichael.rows[1].condition.contains { $0.a.contains("c₀+2") })
        XCTAssertFalse(library["two-component-log"]!.verbatimDefinition!.blocks.contains { $0.kind == "system" })
        let field = try XCTUnwrap(library["extension-field"]?.verbatimDefinition?.blocks.first { $0.kind == "set" })
        XCTAssertEqual(field.rows.count, 2)
        XCTAssertEqual(field.rows[0].value.first?.a, "ω² = r ∉ R(2, ℤ_q)")
        XCTAssertFalse(library["conjugate"]!.verbatimDefinition!.blocks.flatMap(\.atoms).contains { $0.a.contains("N(z)") })
        // Supplemental prose is still searchable, but does not replace the copied source passage.
        XCTAssertTrue(library.search("нулевым свободным", kind: .definition).contains { $0.id == "polynomial-even" })
    }
    func testSourceExcerptsAreGroupedAndCannotSilentlyOpenWholeDocuments() {
        let locations = [ReferenceLocation(file: "L7", page: 3), ReferenceLocation(file: "N1", page: 94), ReferenceLocation(file: "L7", page: 1), ReferenceLocation(file: "L7", page: 3)]
        let excerpts = ReferenceSourceSelection.excerpts(locations)
        XCTAssertEqual(excerpts.map(\.file), ["L7", "N1"])
        XCTAssertEqual(excerpts.first?.pages, [1, 3])
        XCTAssertEqual(excerpts.first?.indices(pageCount: 10), [0, 2])
        XCTAssertEqual(ReferenceSourceSelection(file: "L7", pages: nil).indices(pageCount: 3), [0, 1, 2])
        for invalid in [[], [0], [-1], [1, 11]] {
            XCTAssertNil(ReferenceSourceSelection(file: "L7", pages: invalid).indices(pageCount: 10))
        }
        XCTAssertNil(ReferenceSourceSelection(file: "L7", pages: nil).indices(pageCount: 0))
    }


    func testSecondExamExercisesAndLectureExcerpts() throws {
        let l = CourseLibrary.shared
        XCTAssertEqual(l.source("KR2N")?.pages,233)
        let exercises = l.search("самостоятельное",kind:.theorem).filter(\.isProofExercise)
        for id in ["root-gcd","prime-power-square-unity","two-square-obstruction","elliptic-sum-formulas",
                   "elliptic-double-formulas","elliptic-group","fermat-bound","strong-bound"] {
            XCTAssertTrue(exercises.contains { $0.id == id },id)
        }
        for id in ["sequence-period","elliptic-doubling","elliptic-group-order","elliptic-point-order",
                   "fermat-test","fermat-witness","carmichael-number","strong-witness","miller-rabin","solovay-strassen"] {
            let item = try XCTUnwrap(l[id])
            XCTAssertFalse(item.isArchived)
            XCTAssertEqual(item.verbatimDefinition?.sources.first?.file,"KR2N")
        }
        XCTAssertEqual(l.search("Кармайкла",kind:.definition).first?.id,"carmichael-number")
        let induction = try XCTUnwrap(l["prime-power-square-unity"])
        XCTAssertTrue(induction.proof.first?.heading?.contains("индукции") == true)
        XCTAssertEqual(ReferenceSourceSelection.excerpts(induction.sources).first?.pages,[134,135])
        XCTAssertTrue(l["euler-jacobi-witness"]!.sources.contains { $0.file == "KR2Photo" })
    }

    func testStrongWitnessBoundForSmallOddComposites() {
        for m in stride(from:9,through:155,by:2) where (2..<m).contains(where:{ m % $0 == 0 }) {
            var d = m-1
            while d % 2 == 0 { d /= 2 }
            let units = (1..<m).filter { Mod64.gcd(UInt64($0),UInt64(m)) == 1 }
            let passing = units.filter { a in
                var x = (0..<d).reduce(1) { r,_ in r*a % m }
                if x == 1 { return true }
                var e = d
                while e < m-1 {
                    if x == m-1 { return true }
                    x = (x*x) % m
                    e *= 2
                }
                return false
            }
            if m == 9 { XCTAssertEqual(passing,[1,8]) }
            else { XCTAssertLessThanOrEqual(4*passing.count,units.count,"m = \(m)") }
        }
    }
}
