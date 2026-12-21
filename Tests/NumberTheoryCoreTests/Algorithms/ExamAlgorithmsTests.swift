import XCTest
@testable import NumberTheoryCore

final class ExamAlgorithmsTests: XCTestCase {
    func testDixonUsesGivenSmoothSquaresAndParity() throws {
        for supplied in ["9, 16", "16, 9"] {
            let result = try ExamAlgorithms.dixon("35",bound:"11",bases:supplied,check:{})
            XCTAssertEqual(result.answer,"35 = 5 · 7")
            XCTAssertTrue(result.lines.contains { $0.text.contains("α_{2}") })
            XCTAssertTrue(result.lines.contains { $0.text.contains("I = {1, 2}") })
            XCTAssertTrue(result.lines.contains { $0.products.contains { $0.a == 9 && $0.b == 16 || $0.a == 16 && $0.b == 9 } })
        }
        XCTAssertEqual(try ExamAlgorithms.dixon("7081",bound:"",bases:"",check:{}).answer,"7081 = 73 · 97")
        let lecture = try ExamAlgorithms.dixon("5083",bound:"",bases:"",check:{})
        XCTAssertEqual(lecture.answer,"5083 = 13 · 17 · 23")
        XCTAssertTrue(lecture.lines.contains { $0.text == "B = [log_{2}⌈log_{2} m⌉] = [log_{2}⌈log_{2} 5083⌉] = [log_{2} 13] = 3" })
        XCTAssertEqual(lecture.lines.filter { $0.text == "a_{i} = ⌈√(im)⌉, b_{i} = a_{i}^{2} − im" }.count, 1)
        XCTAssertFalse(lecture.lines.contains { $0.text.contains("r_{") })
        XCTAssertTrue(lecture.lines.contains { $0.text.contains("45796 − 45747 = 49") })
        XCTAssertTrue(lecture.lines.contains { $0.text == "a_{1} = ⌈√(1 · 221)⌉ = ⌈√221⌉ = 15" })
        XCTAssertTrue(lecture.lines.contains { $0.text.contains("НОД(5083, |214 − 7|)") })
        XCTAssertEqual(try ExamAlgorithms.dixon("7493",bound:"",bases:"",check:{}).answer,"7493 = 59 · 127")
        XCTAssertTrue(try ExamAlgorithms.dixon("35",bound:"11",bases:"9",check:{}).answer.contains("не завершено"))
    }

    func testDixonGivenListUsesFactorBaseAndOptionalParity() throws {
        for parity in ["", "(0, 1, 0)", "010"] {
            let result = try ExamAlgorithms.dixon("6649",bound:"",bases:"356, 82, 496",
                                                  givenPrimes:"(2, 3, 5)",targetParity:parity,check:{})
            XCTAssertEqual(result.answer,"6649 = 61 · 109")
            XCTAssertTrue(result.lines.contains { $0.text == "F = (2, 3, 5)" })
            XCTAssertTrue(result.lines.contains { $0.text.contains("α_{1} = (0, 4, 1) mod 2 = (0, 0, 1)") })
            XCTAssertTrue(result.lines.contains { $0.text.contains("I = {2, 3}") })
            XCTAssertTrue(result.lines.contains { $0.text.contains("√(75 · 3) = √225 = 15") })
            XCTAssertTrue(result.lines.contains { $0.text.contains("НОД(793, 6649) = 61") })
            XCTAssertTrue(result.lines.contains { $0.products.contains { $0.a == 82 && $0.b == 82 } })
            XCTAssertTrue(result.lines.contains { $0.products.contains { $0.a == 82 && $0.b == 496 } })
        }
        let reordered = try ExamAlgorithms.dixon("6649",bound:"",bases:"356, 82, 496",
                                                 givenPrimes:"5, 2, 3",targetParity:"0 0 1",check:{})
        XCTAssertEqual(reordered.answer,"6649 = 61 · 109")
        let unmatched = try ExamAlgorithms.dixon("6649",bound:"",bases:"356, 82, 496",
                                                 givenPrimes:"2 3 5",targetParity:"0 0 1",check:{})
        XCTAssertTrue(unmatched.answer.contains("не завершено"))
        let zero = try ExamAlgorithms.dixon("221",bound:"",bases:"15",givenPrimes:"2",targetParity:"0",check:{})
        XCTAssertEqual(zero.answer,"221 = 13 · 17")
        for (primes,bases,parity) in [("2, 4", "82", ""), ("2, 2", "82", ""),
                                     ("2 3 5", "82", "01"), ("2 3 5", "82", "012")] {
            XCTAssertThrowsError(try ExamAlgorithms.dixon("6649",bound:"",bases:bases,givenPrimes:primes,
                                                          targetParity:parity,check:{}))
        }
    }

    func testDixonGivenVectorGeneratesCandidatesAndSkipsTrivialRelation() throws {
        let result = try ExamAlgorithms.dixon("6649",bound:"",givenPrimes:"2, 3, 5",targetParity:"0, 1, 0",check:{})
        let lines = result.lines.map(\.text)
        XCTAssertEqual(result.answer,"6649 = 61 · 109")
        XCTAssertTrue(lines.contains("F = (2, 3, 5)"))
        XCTAssertTrue(lines.contains { $0.contains("α_{1} = (0, 1, 2) mod 2 = (0, 1, 0)") })
        XCTAssertTrue(lines.contains { $0.contains("I = {1, 4}") })
        XCTAssertTrue(lines.contains("150 ≡ 150"))
        XCTAssertTrue(lines.contains("a_{37} = ⌈√(37 · 6649)⌉ = ⌈√246013⌉ = 496"))
        let pair = try XCTUnwrap(lines.firstIndex { $0.contains("I = {1, 37}") })
        XCTAssertEqual(Array(lines.dropFirst(pair+1).prefix(6)), [
            "x ≡ a_{1} · a_{37} ≡ 82 · 496 ≡ 778",
            "y = √(b_{1} · b_{37}) = √(75 · 3) = √225 = 15",
            "778^{2} ≡ 15^{2}, 778 ≢ ±15",
            "d_{1} = НОД(778 − 15, 6649) = НОД(763, 6649) = 109",
            "d_{2} = НОД(778 + 15, 6649) = НОД(793, 6649) = 61",
            "61 · 109 = 6649"
        ])
        XCTAssertEqual(result.lines[pair+1].modulus,6649)
        XCTAssertEqual(result.lines[pair+1].products.first?.a,82)
        XCTAssertEqual(result.lines[pair+1].products.first?.b,496)
        XCTAssertEqual(try ExamAlgorithms.dixon("6649",bound:"",givenPrimes:"2, 3, 5",check:{}).answer,"6649 = 61 · 109")
        XCTAssertEqual(try ExamAlgorithms.dixon("221",bound:"",targetParity:"00",check:{}).answer,"221 = 13 · 17")
        XCTAssertEqual(try ExamAlgorithms.dixon("35",bound:"11",bases:"9, 16",targetParity:"00001",check:{}).answer,"35 = 5 · 7")
        XCTAssertThrowsError(try ExamAlgorithms.dixon("6649",bound:"",targetParity:"010",check:{}))
        XCTAssertThrowsError(try ExamAlgorithms.dixon("6649",bound:"",givenPrimes:"2, 3, 5",targetParity:"0, 1",check:{}))
        let zero = try ExamAlgorithms.dixon("221",bound:"",givenPrimes:"2",targetParity:"0",check:{})
        XCTAssertEqual(zero.answer,"221 = 13 · 17")
    }

    func testAdlemanSolvesTheLectureAndPracticeSystems() throws {
        let cases: [(UInt64,UInt64,UInt64)] = [(13,7,73),(37,47,59),(2,3,5),(3,5,7),(2,7,19)]
        for (a,b,q) in cases {
            let expected = try XCTUnwrap((0..<(q-1)).first { (try? Mod64.power(a,$0,q)) == b })
            let answer = try ExamAlgorithms.adleman(a:String(a),b:String(b),q:String(q),bound:"",check:{})
            XCTAssertEqual(answer.answer,"x ≡ \(expected) (mod \(q-1))")
            if q == 59 {
                let lines = answer.lines.map(\.text)
                XCTAssertTrue(lines.contains("B = [log_{2}⌈log_{2} q⌉] = [log_{2}⌈log_{2} 59⌉] = [log_{2} 6] = 3"))
                XCTAssertEqual(lines.filter { $0.hasPrefix("c_{") && $0.contains(" ≡ ") }.count,6)
                XCTAssertTrue(lines.contains { $0.hasSuffix("34y_{1} ≡ 3y_{2}") })
                let system = try XCTUnwrap(answer.lines.firstIndex(where: { $0.isSystem }))
                XCTAssertEqual(answer.lines[system].text, "34y_{1} − 3y_{2} ≡ 0\n2y_{1} + y_{2} ≡ 2")
                XCTAssertEqual(answer.lines[system].modulus, 58)
                let matrixLine = answer.lines[system+1]
                XCTAssertEqual(matrixLine.modulus,58)
                XCTAssertEqual(matrixLine.matrices.map(\.rows), [
                    [["34","−3","0"],["2","1","2"]],
                    [["2","1","2"],["34","−3","0"]],
                    [["2","1","2"],["0","−20","−34"]],
                    [["40","20","40"],["0","−20","−34"]],
                    [["40","0","6"],["0","−20","−34"]]
                ])
                XCTAssertEqual(matrixLine.matrices.map(\.operation),["", "P_{1,2}", "M_{2,1}(−17)", "M_{1}(20)", "M_{1,2}(1)"])
                XCTAssertEqual(matrixLine.matrices.filter(\.implies).map(\.operation),["M_{1}(20)"])
                XCTAssertEqual(lines[system+2],"40y_{1} ≡ 6\n−20y_{2} ≡ −34")
                XCTAssertTrue(lines.contains { $0.contains("⇒ 20y_{1} ≡ 3") })
                XCTAssertTrue(lines.contains("x + δ ≡ 5y_{1} ≡ 5 · 19 ≡ 37"))
            } else if q == 73 {
                XCTAssertTrue(answer.lines.contains { $0.isSystem && $0.modulus == 72 })
                XCTAssertEqual(Set(answer.lines.filter { !$0.matrices.isEmpty }.compactMap(\.modulus)),Set([8,9]))
            }
        }
        XCTAssertThrowsError(try ExamAlgorithms.adleman(a:"4",b:"3",q:"7",bound:"3",check:{}))
    }

    func testTriplingIncludesVerticalTangentAndVerticalSecant() throws {
        let sample = try ExamAlgorithms.triple(a:"3",b:"5",x:"10",y:"1",p:"11",check:{})
        XCTAssertEqual(sample.answer,"3A = (4, 2)")
        let rows = sample.lines.map(\.text)
        XCTAssertEqual(Array(rows.dropFirst()), [
            "λ_{2A} ≡ ⟦3x_{A}^{2} + a¦2y_{A}⟧ = ⟦3 · 10^{2} + 3¦2 · 1⟧ = ⟦303¦2⟧ ≡ ⟦6¦2⟧ = 3",
            "C_{2A} = y_{A} − λ_{2A} · x_{A} = 1 − 3 · 10 = −29 ≡ 4",
            "x_{2A} ≡ λ_{2A}^{2} − 2x_{A}\ny_{2A} ≡ −(λ_{2A} · x_{2A} + C_{2A})",
            "x_{2A} = 3^{2} − 2 · 10 = −11 ≡ 0",
            "y_{2A} = −(3 · 0 + 4) = −4 ≡ 7",
            "2A = (0, 7)",
            "7^{2} = 49 ≡ 5 ⇒ 2A ∈ E",
            "3A = 2A + A",
            "λ_{A+B} ≡ ⟦y_{A} − y_{B}¦x_{A} − x_{B}⟧",
            "C_{A+B} ≡ y_{A} − λ_{A+B} · x_{A}",
            "x_{A+B} ≡ λ_{A+B}^{2} − x_{A} − x_{B}",
            "λ_{3A} ≡ ⟦7 − 1¦0 − 10⟧ = ⟦6¦−10⟧ ≡ ⟦6¦1⟧ = 6",
            "C_{3A} = 7 − 6 · 0 = 7",
            "x_{3A} = 6^{2} − 0 − 10 = 26 ≡ 4",
            "y_{3A} = −(6 · 4 + 7) = −31 ≡ 2",
            "3A = (4, 2)",
        ])
        XCTAssertEqual(sample.lines[1].reductions, ["303"])
        XCTAssertEqual(sample.lines[2].reductions, ["−29"])
        XCTAssertEqual(sample.lines[4].reductions, ["−11"])
        XCTAssertEqual(sample.lines[7].reductions, ["49"])
        XCTAssertEqual(sample.lines[12].reductions, ["−10"])
        XCTAssertEqual(sample.lines[15].reductions, ["−31"])
        let table = try DoublingSolver.solve(a: sample.lines[1].reductions[0], b: "1", modulus: "11")
        XCTAssertEqual(table.answer, Natural(6))
        XCTAssertEqual(table.table?.multiplier, Natural(303))
        XCTAssertTrue(sample.lines[3].isSystem)
        XCTAssertEqual(sample.lines[3].modulus, 11)

        let adjusted = try ExamAlgorithms.triple(a:"0",b:"2",x:"3",y:"2",p:"5",check:{})
        XCTAssertTrue(adjusted.lines[1].text.hasSuffix("≡ ⟦2 + 2 · 5¦4⟧ = ⟦12¦4⟧ = 3"))
        XCTAssertEqual(adjusted.lines[1].modulus,5)
        XCTAssertEqual(adjusted.answer,"3A = O")

        let verticalTangent = try ExamAlgorithms.triple(a:"1",b:"0",x:"0",y:"0",p:"5",check:{})
        XCTAssertEqual(verticalTangent.answer,"3A = (0, 0)")
        XCTAssertTrue(verticalTangent.lines.contains { $0.text == "3A = 2A + A = O + A = A" })
        let verticalSecant = try ExamAlgorithms.triple(a:"0",b:"1",x:"0",y:"1",p:"5",check:{})
        XCTAssertEqual(verticalSecant.answer,"3A = O")
        XCTAssertTrue(verticalSecant.lines.contains { $0.text.contains("2A = −A ⇒ 3A = O") })
        XCTAssertThrowsError(try ExamAlgorithms.triple(a:"3",b:"5",x:"10",y:"2",p:"11",check:{}))
    }

    func testEulerJacobiWitnessAndLiar() throws {
        let shared = try ExamAlgorithms.witness(a:"14",modulus:"63",check:{})
        XCTAssertEqual(shared.answer,"14 является свидетелем составности.")
        XCTAssertTrue(shared.lines.contains { $0.text == "НОД(63, 14) = 7" })
        XCTAssertEqual(shared.lines[1].text, "⟦a¦m⟧_{J} ≡ a^{⟦m − 1¦2⟧}")
        XCTAssertFalse(shared.lines.contains { $0.text.hasPrefix("14^{") })

        for (a, m, residue) in [(5, 77, 4), (17, 123, 65)] {
            let earlyPower = try ExamAlgorithms.witness(a:String(a),modulus:String(m),check:{})
            XCTAssertEqual(earlyPower.answer,"\(a) является свидетелем составности.")
            XCTAssertTrue(earlyPower.lines.contains { $0.text.hasPrefix("\(a)^{\((m-1)/2)} =") && $0.text.hasSuffix("≡ \(residue)") })
            XCTAssertEqual(earlyPower.lines[2].text, "\(a)^{⟦\(m) − 1¦2⟧} = \(a)^{⟦\(m - 1)¦2⟧} = \(a)^{\((m - 1) / 2)}")
            XCTAssertEqual(earlyPower.lines.dropLast().last?.text, "⟦\(a)¦\(m)⟧_{J} ∈ {−1, 0, 1}")
            XCTAssertEqual(earlyPower.lines.last?.text, "\(residue) ≢ −1,   \(residue) ≢ 0,   \(residue) ≢ 1 ⇒ \(m) составное")
            XCTAssertEqual(earlyPower.lines.last?.modulus, UInt64(m))
            XCTAssertFalse(earlyPower.lines.contains { $0.text.hasPrefix("НОД(") })
            XCTAssertFalse(earlyPower.lines.contains { $0.text.hasPrefix("⟦\(a)¦\(m)⟧_{J} =") })
        }

        let mismatch = try ExamAlgorithms.witness(a:"88",modulus:"133",check:{})
        XCTAssertEqual(mismatch.answer,"88 является свидетелем составности.")
        let power = try XCTUnwrap(mismatch.lines.firstIndex { $0.text.hasPrefix("88^{66} =") && $0.text.hasSuffix("≡ 1") })
        let symbol = try XCTUnwrap(mismatch.lines.firstIndex { $0.text.hasPrefix("⟦88¦133⟧_{J} =") && $0.text.hasSuffix(" = −1") })
        XCTAssertLessThan(power, symbol)
        XCTAssertEqual(mismatch.lines.last?.text,"⟦88¦133⟧_{J} = −1 ≡ 132 ≢ 1 ≡ 88^{66}")
        XCTAssertEqual(mismatch.lines.last?.modulus,133)

        let passed = try ExamAlgorithms.witness(a:"62",modulus:"231",check:{})
        XCTAssertEqual(passed.answer,"62 является свидетелем простоты.")
        XCTAssertEqual(passed.lines.last?.text,"⟦62¦231⟧_{J} = −1 ≡ 230 ≡ 62^{115}")
    }

    func testEulerJacobiRejectsInputsOutsideLectureRange() throws {
        for (a,m) in [("2","3"),("3","12"),("1","11"),("10","11"),("11","11"),("-2","11"),("18446744073709551616","11")] {
            XCTAssertThrowsError(try ExamAlgorithms.witness(a:a,modulus:m,check:{}), "a = \(a), m = \(m)")
        }
        let lower = try ExamAlgorithms.witness(a:"2",modulus:"5",check:{})
        let upper = try ExamAlgorithms.witness(a:"3",modulus:"5",check:{})
        XCTAssertTrue(lower.answer.contains("простоты"))
        XCTAssertTrue(upper.answer.contains("простоты"))
    }
}
