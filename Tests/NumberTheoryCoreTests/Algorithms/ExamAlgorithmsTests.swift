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
                XCTAssertEqual(matrixLine.matrices.filter(\.implies).map(\.operation),["R_{1} ← 20R_{1}"])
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
        XCTAssertTrue(sample.lines.contains { $0.text == "2A = (0, 7)" })
        XCTAssertTrue(sample.lines.contains { $0.text.contains("⟦303¦2⟧") })
        XCTAssertTrue(sample.lines.contains { $0.text.contains("⟦6¦−10⟧") })
        XCTAssertTrue(sample.lines.contains { $0.text.contains("81 = 4^{3}") && $0.text.contains("3A ∈ E") })
        XCTAssertEqual(try ExamAlgorithms.triple(a:"1",b:"0",x:"0",y:"0",p:"5",check:{}).answer,"3A = (0, 0)")
        XCTAssertEqual(try ExamAlgorithms.triple(a:"0",b:"1",x:"0",y:"1",p:"5",check:{}).answer,"3A = O")
        XCTAssertThrowsError(try ExamAlgorithms.triple(a:"3",b:"5",x:"10",y:"2",p:"11",check:{}))
    }

    func testEulerJacobiWitnessAndLiar() throws {
        let example = try ExamAlgorithms.witness(a:"17",modulus:"123",check:{})
        XCTAssertTrue(example.answer.contains("свидетель составности"))
        XCTAssertTrue(example.lines.contains { $0.text.contains("65 ∉") })
        XCTAssertTrue(example.lines.contains { $0.text == "61 = 32 + 16 + 8 + 4 + 1" })
        XCTAssertTrue(try ExamAlgorithms.witness(a:"2",modulus:"561",check:{}).answer.contains("проходит тест"))
        XCTAssertTrue(try ExamAlgorithms.witness(a:"3",modulus:"15",check:{}).answer.contains("делитель 3"))
        XCTAssertTrue(try ExamAlgorithms.witness(a:"-2",modulus:"11",check:{}).answer.contains("проходит тест"))
        XCTAssertThrowsError(try ExamAlgorithms.witness(a:"3",modulus:"12",check:{}))
    }
}
