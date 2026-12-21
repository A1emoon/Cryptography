import Foundation

struct ExamMatrix: Sendable, Equatable {
    let rows: [[String]]
    var operation = ""
    var implies = false
}

struct ExamLine: Sendable {
    let text: String
    var modulus: UInt64? = nil
    var products: [RecordedProduct] = []
    var reductions: [String] = []
    var reason: String = ""
    var isSystem = false
    var matrices: [ExamMatrix] = []
}

struct ExamSolution: Sendable {
    var lines: [ExamLine] = []
    var answer = ""
    private struct PowerKey: Hashable, Sendable {
        let base: UInt64
        let exponent: UInt64
        let modulus: UInt64
    }
    private var writtenPowers: [PowerKey: UInt64] = [:]

    mutating func write(
        _ text: String, mod: UInt64? = nil, work: [(UInt64, UInt64)] = [],
        reductions: [String] = [], reason: String = ""
    ) {
        let products = mod.map { modulus in
            work.enumerated().map { index, operands in
                RecordedProduct(id: String(index), a: operands.0, b: operands.1, modulus: modulus)
            }
        } ?? []
        lines.append(ExamLine(text: text, modulus: mod, products: products, reductions: reductions, reason: reason))
    }

    mutating func writeSystem(_ equations: [String], mod: UInt64) {
        lines.append(ExamLine(text: equations.joined(separator: "\n"), modulus: mod, isSystem: true))
    }

    mutating func writeMatrices(_ matrices: [ExamMatrix], mod: UInt64) {
        lines.append(ExamLine(text:"",modulus:mod,matrices:matrices))
    }

    mutating func power(_ a: UInt64, _ e: UInt64, _ m: UInt64, check: () throws -> Void) throws -> UInt64 {
        let base = String(a)
        let key = PowerKey(base:a,exponent:e,modulus:m)
        if let result = writtenPowers[key] { return result }
        if e == 0 { write("\(base)^{0} = 1"); writtenPowers[key] = 1; return 1 }
        var bit: UInt64 = 1, residue = a, squares: [(UInt64, UInt64)] = [(1,a)]
        while bit <= e / 2 {
            try check()
            let squareKey = PowerKey(base:a,exponent:bit*2,modulus:m)
            let next: UInt64
            if let known = writtenPowers[squareKey] {
                next = known
            } else {
                next = Mod64.multiply(residue,residue,m)
                let raw = Natural(residue) * Natural(residue)
                write("\(base)^{\(bit*2)} " + (bit == 1 ? "=" : "≡") + " \(residue) · \(residue) = \(raw) ≡ \(next)", mod:m, work:[(residue,residue)])
                writtenPowers[squareKey] = next
            }
            bit *= 2; residue = next; squares.append((bit,residue))
        }
        let selected = squares.reversed().filter { e & $0.0 != 0 }
        if selected.count == 1 { return selected[0].1 }
        write("\(e) = " + selected.map { String($0.0) }.joined(separator: " + "))
        let powers = selected.map { $0.0 == 1 ? base : "\(base)^{\($0.0)}" }.joined(separator: " · ")
        write("\(base)^{\(e)} = " + powers + " ≡ " + selected.map { String($0.1) }.joined(separator: " · "), mod:m)
        var product = selected[0].1
        var accumulatedExponent = selected[0].0
        for (exponent, value) in selected.dropFirst() {
            let next = Mod64.multiply(product,value,m)
            let previous = accumulatedExponent
            accumulatedExponent += exponent
            write("\(base)^{\(accumulatedExponent)} = \(base)^{\(previous)} · \(base)^{\(exponent)} ≡ \(product) · \(value) = \(Natural(product)*Natural(value)) ≡ \(next)",mod:m,work:[(product,value)])
            product = next
            writtenPowers[PowerKey(base:a,exponent:accumulatedExponent,modulus:m)] = next
        }
        return product
    }
}

enum ExamInputError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case .message(let value) = self { return value }; return nil }
}

enum ExamAlgorithms {
    private static func sub(_ a: UInt64,_ b: UInt64,_ m: UInt64) -> UInt64 { a >= b ? a-b : m-(b-a) }
    private static func neg(_ a: UInt64,_ m: UInt64) -> UInt64 { a == 0 ? 0 : m-a }
    private static func inverse(_ a: UInt64,_ m: UInt64) -> UInt64? {
        var r = m, s = a % m, x: UInt64 = 0, y: UInt64 = 1
        while s != 0 {
            let quotient = r/s
            (r,s) = (s,r%s)
            (x,y) = (y,sub(x,Mod64.multiply(quotient%m,y,m),m))
        }
        return r == 1 ? x : nil
    }
    private static func sqrtFloor(_ n: UInt64) -> UInt64 {
        var root = UInt64(Double(n).squareRoot())
        while root > 0 && root > n/root { root -= 1 }
        while root+1 <= n/(root+1) { root += 1 }
        return root
    }
    private static func factorBase(_ raw: String, modulus: UInt64, forAdleman: Bool = false,
                                   into out: inout ExamSolution, check: () throws -> Void) throws -> [UInt64] {
        let bound: UInt64
        if raw.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
            let bits = UInt64(64 - (modulus - 1).leadingZeroBitCount)
            let rounded = forAdleman ? UInt64(64 - (bits - 1).leadingZeroBitCount) : UInt64(63 - bits.leadingZeroBitCount)
            let symbol = forAdleman ? "q" : "m"
            let formula = "[log_{2}⌈log_{2} \(symbol)⌉] = [log_{2}⌈log_{2} \(modulus)⌉] = [log_{2} \(bits)] = \(rounded)"
            let rounding = forAdleman ? "вверх" : "вниз"
            let reason = "Внутренние ⌈ ⌉ округляют вверх. В этой формуле внешние [ ] означают округление \(rounding), как в числовом примере конспекта."
            bound = max(2, rounded)
            if bound == rounded {
                out.write("B = " + formula, reason: reason)
            } else {
                out.write(formula, reason: reason)
                out.write("B = max(2, \(rounded)) = \(bound)")
            }
        } else {
            bound = try Mod64.modulus(raw)
            out.write("B = \(bound) (по условию)")
        }
        guard bound <= 97 else { throw ExamInputError.message("Введите границу факторной базы B от 2 до 97.") }
        var primes: [UInt64] = []
        for p in 2...bound where !forAdleman || p < modulus {
            if try Prime64.isPrime(p,check:check) { primes.append(p) }
        }
        let restriction = forAdleman && bound >= modulus ? ", p < q" : ""
        out.write("F(B) = {p ∈ ℙ ∣ p ≤ B\(restriction)} = {" + primes.map(String.init).joined(separator: ", ") + "}")
        return primes
    }
    private static func smooth(_ value: UInt64, _ primes: [UInt64]) -> (powers: [UInt64], remainder: UInt64) {
        guard value > 0 else { return (primes.map{_ in 0},0) }
        var rest = value
        let powers = primes.map { prime -> UInt64 in
            var exponent: UInt64 = 0
            while rest % prime == 0 { rest /= prime; exponent += 1 }
            return exponent
        }
        return (powers,rest)
    }
    private static func expansion(_ powers: [UInt64], _ primes: [UInt64]) -> String {
        let terms = zip(primes,powers).filter{$0.1 > 0}.map { $0.1 == 1 ? String($0.0) : "\($0.0)^{\($0.1)}" }
        return terms.isEmpty ? "1" : terms.joined(separator:" · ")
    }
    private static func gcdTrace(_ m: UInt64, _ d: UInt64, _ out: inout ExamSolution) -> UInt64 {
        var a = m, b = d
        while b != 0 { out.write("\(a) = \(b) · \(a/b) + \(a%b)"); (a,b) = (b,a%b) }
        out.write("НОД(\(m), \(d)) = \(a)")
        return a
    }

    private static func binaryGCDTrace(_ m: UInt64, _ difference: UInt64, _ out: inout ExamSolution) -> UInt64 {
        // Dixon has already removed the factor 2, so the two arguments cannot both be even.
        var a = m, b = difference
        var chain = ["НОД(\(a), \(b))"]
        while b != 0 && a != b {
            if a.isMultiple(of:2) { a /= 2 }
            else if b.isMultiple(of:2) { b /= 2 }
            else if a > b { a -= b }
            else { b -= a }
            chain.append("НОД(\(a), \(b))")
            if chain.count == 6 { out.write(chain.joined(separator:" = ")); chain = [chain.last!] }
        }
        chain.append(String(a))
        out.write(chain.joined(separator:" = "),reason:"Если один аргумент чётный, а другой нечётный, делим чётный на 2. Для двух нечётных заменяем больший на разность.")
        return a
    }

    static func dixon(_ input: String, bound: String, bases: String = "", givenPrimes: String = "",
                      targetParity: String = "", check: () throws -> Void) throws -> ExamSolution {
        func entries(_ raw: String) -> [Substring] {
            raw.split { $0.isWhitespace || ",;()[]{}".contains($0) }
        }
        let m = try Mod64.modulus(input)
        let supplied = try entries(bases).map { try Mod64.integer(String($0),name:"aᵢ") }
        guard supplied.count <= 512 else { throw ExamInputError.message("Введите не более 512 чисел aᵢ.") }
        let explicitBase: [UInt64]?
        if givenPrimes.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
            explicitBase = nil
        } else {
            let tokens = entries(givenPrimes)
            guard (1...64).contains(tokens.count) else {
                throw ExamInputError.message("Укажите факторную базу из 1–64 простых чисел.")
            }
            var primes: [UInt64] = []
            var seen: Set<UInt64> = []
            for token in tokens {
                guard let prime = UInt64(token), try Prime64.isPrime(prime,check:check), seen.insert(prime).inserted else {
                    throw ExamInputError.message("Факторная база должна состоять из различных простых чисел.")
                }
                primes.append(prime)
            }
            explicitBase = primes
        }

        let target: [UInt64]?
        if targetParity.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
            target = nil
        } else {
            let items = entries(targetParity)
            let bits = items.count == 1 ? items[0].map(String.init) : items.map(String.init)
            guard !bits.isEmpty, bits.allSatisfy({ $0 == "0" || $0 == "1" }) else {
                throw ExamInputError.message("Вектор чётности должен состоять из 0 и 1.")
            }
            target = bits.map { $0 == "1" ? 1 : 0 }
        }

        var out = ExamSolution()
        out.write("m = \(m)")
        let originalPrimes: [UInt64]?
        if let target {
            let primes = try explicitBase ?? factorBase(bound,modulus:m,into:&out,check:check)
            guard target.count == primes.count else {
                let base = primes.map(String.init).joined(separator:", ")
                throw ExamInputError.message("Для базы (\(base)) нужно \(primes.count) координат вектора чётности.")
            }
            originalPrimes = primes
        } else {
            originalPrimes = explicitBase
        }
        var wrotePairFormulas = false
        func find(_ n: UInt64, candidates: [DecimalInteger], into out: inout ExamSolution) throws -> UInt64? {
            if n.isMultiple(of:2) { return 2 }
            if n != m { out.write("m = \(n)") }
            let localBase = n == m ? explicitBase : nil
            let primes: [UInt64]
            if n == m, let originalPrimes {
                primes = originalPrimes
                if localBase != nil {
                    out.write("F = (" + primes.map(String.init).joined(separator:", ") + ")")
                }
            } else {
                primes = try factorBase(bound,modulus:n,into:&out,check:check)
            }
            let soughtParity = n == m ? target : nil
            let compact = localBase != nil || soughtParity != nil
            if let soughtParity {
                let explanation = soughtParity.contains(1)
                    ? "Ищем строки с этим вектором. Сумма двух одинаковых векторов равна нулю по модулю 2."
                    : "Нулевой вектор означает, что все показатели чётные и остаток уже является квадратом."
                out.write("α = (" + soughtParity.map(String.init).joined(separator:", ") + ")",reason:explanation)
            }
            let smoothSet = localBase == nil ? "S(m, B)" : "S(m, F)"
            if candidates.isEmpty && !wrotePairFormulas {
                if soughtParity != nil { out.write("i = 1, 2, …") }
                out.write("a_{i} = ⌈√(im)⌉, b_{i} = a_{i}^{2} − im")
                wrotePairFormulas = true
            } else if !candidates.isEmpty {
                out.write("b_{i} = a_{i}^{2} mod m")
            }
            var rows: [(a: UInt64, b: UInt64, powers: [UInt64], index: Int)] = []
            var pivots: [Int:(mask:UInt64, combination:Set<Int>)] = [:]
            var dependencies: [Set<Int>] = []
            func attempt(_ x: UInt64, _ y: UInt64, _ out: inout ExamSolution) -> UInt64? {
                if x == y || x == neg(y,n) {
                    if !compact { out.write("\(x)^{2} ≡ \(y)^{2}",mod:n) }
                    out.write("\(x) ≡ \(x == y ? "" : "−")\(y)",mod:n,reason:"Лемма Лежандра требует сравнимости квадратов и несовпадения оснований с точностью до знака.")
                    return nil
                }
                let difference = x >= y ? x-y : y-x
                let reason = "По лемме Лежандра НОД(m, x − y) даёт нетривиальный делитель."
                if compact {
                    out.write("\(x)^{2} ≡ \(y)^{2}, \(x) ≢ ±\(y)",mod:n,reason:reason)
                    let first = Mod64.gcd(n,difference)
                    let second = Mod64.gcd(n,Mod64.add(x,y,n))
                    let subtraction = x >= y ? "\(x) − \(y)" : "|\(x) − \(y)|"
                    let sum = Natural(x) + Natural(y)
                    out.write("d_{1} = НОД(\(subtraction), \(n)) = НОД(\(difference), \(n)) = \(first)")
                    out.write("d_{2} = НОД(\(x) + \(y), \(n)) = НОД(\(sum), \(n)) = \(second)")
                    return first > 1 && first < n ? first : nil
                }
                out.write("\(x)^{2} ≡ \(y)^{2}",mod:n)
                out.write("\(x) ≢ ±\(y)",mod:n,reason:reason)
                out.write("d = НОД(m, |x − y|) = НОД(\(n), |\(x) − \(y)|) = НОД(\(n), \(difference))")
                let factor = binaryGCDTrace(n,difference,&out)
                return factor > 1 && factor < n ? factor : nil
            }
            func tryRelation(_ selected: Set<Int>, _ out: inout ExamSolution) -> UInt64? {
                let relation = selected.sorted().map{rows[$0]}
                let indices = relation.map{String($0.index)}.joined(separator:", ")
                if compact && relation.count == 2 {
                    let first = relation[0], second = relation[1]
                    let vector = "(" + first.powers.map { String($0 % 2) }.joined(separator:", ") + ")"
                    let zero = "(" + primes.map { _ in "0" }.joined(separator:", ") + ")"
                    out.write("α_{\(first.index)} = α_{\(second.index)} = \(vector) ⇒ α_{\(first.index)} ⊕ α_{\(second.index)} = \(zero), I = {\(indices)}")
                    let x = Mod64.multiply(first.a,second.a,n)
                    out.write("x ≡ a_{\(first.index)} · a_{\(second.index)} ≡ \(first.a) · \(second.a) ≡ \(x)",mod:n,work:[(first.a,second.a)])
                    let square = Natural(first.b) * Natural(second.b)
                    // The square root of the product is at most the greater of the two residues.
                    var y: UInt64 = 1
                    for j in primes.indices {
                        for _ in 0..<((first.powers[j] + second.powers[j])/2) { y *= primes[j] }
                    }
                    out.write("y = √(b_{\(first.index)} · b_{\(second.index)}) = √(\(first.b) · \(second.b)) = √\(square) = \(y)")
                    return attempt(x,y,&out)
                }
                if let soughtParity {
                    let vector = "(" + soughtParity.map(String.init).joined(separator:", ") + ")"
                    let zero = "(" + soughtParity.map { _ in "0" }.joined(separator:", ") + ")"
                    let operands = relation.map { _ in vector }.joined(separator:" ⊕ ")
                    out.write("I = {\(indices)}, ⊕_{i∈I} α_{i} = \(operands)" + (relation.count > 1 ? " = \(zero)" : ""))
                } else {
                    out.write("I = {\(indices)}, ⊕_{i∈I} α_{i} = 0")
                }
                var exponents = primes.map{_ in UInt64(0)}
                var x = relation[0].a
                for row in relation {
                    for j in primes.indices { exponents[j] += row.powers[j] }
                }
                for row in relation.dropFirst() {
                    let next = Mod64.multiply(x,row.a,n)
                    out.write("\(x) · \(row.a) ≡ \(next)",mod:n,work:[(x,row.a)])
                    x = next
                }
                out.write("x ≡ ∏_{i∈I} a_{i} ≡ " + relation.map { String($0.a) }.joined(separator: " · ") + " ≡ \(x)", mod:n)
                let residues = relation.map { String($0.b) }.joined(separator:" · ")
                out.write("∏_{i∈I} b_{i} = \(residues) = \(expansion(exponents,primes)) = (\(expansion(exponents.map{$0/2},primes)))^{2}")
                let y = zip(primes,exponents).reduce(UInt64(1)) { value, item in
                    var product = value
                    for _ in 0..<(item.1/2) {
                        let next = Mod64.multiply(product,item.0,n)
                        out.write("\(product) · \(item.0) ≡ \(next)",mod:n,work:[(product,item.0)])
                        product = next
                    }
                    return product
                }
                out.write("y ≡ √(∏_{i∈I} b_{i}) ≡ \(expansion(exponents.map { $0/2 }, primes)) ≡ \(y)",mod:n)
                return attempt(x,y,&out)
            }
            let count = candidates.isEmpty ? 512 : candidates.count
            for index in 1...count {
                try check()
                let a: UInt64
                let b: UInt64
                if candidates.isEmpty {
                    let (target, overflow) = n.multipliedReportingOverflow(by: UInt64(index))
                    if overflow { break }
                    let floor = sqrtFloor(target)
                    let ceiling = floor * floor == target ? floor : floor + 1
                    a = ceiling % n
                    b = Mod64.multiply(a,a,n)
                    out.write("a_{\(index)} = ⌈√(\(index) · \(n))⌉ = ⌈√\(target)⌉ = \(ceiling)")
                    let square = Natural(ceiling) * Natural(ceiling)
                    let difference = square - Natural(target)
                    let alreadyReduced = difference == Natural(b)
                    let prefix = alreadyReduced ? "b_{\(index)} = " : ""
                    out.write("\(prefix)\(ceiling)^{2} − \(index) · \(n) = \(ceiling) · \(ceiling) − \(target) = \(square) − \(target) = \(difference)",
                              mod:n,work:[(ceiling,ceiling)])
                    if !alreadyReduced { out.write("b_{\(index)} = (a_{\(index)}^{2} − \(index) · \(n)) mod \(n) = \(difference) mod \(n) = \(b)") }
                } else {
                    let supplied = candidates[index-1]
                    a = try Mod64.residue(supplied,n,check:check)
                    let square = try DoublingSolver.solve(a:String(a),b:String(a),modulus:String(n),checkCancellation:check)
                    guard let residue = UInt64(square.answer.description) else { throw NumberTheoryError.invariant }
                    b = residue
                    if supplied.description != String(a) {
                        out.write("a_{\(index)} = \(supplied) ≡ \(a)",mod:n)
                    }
                    out.write("a_{\(index)}^{2} ≡ \(a)^{2} = \(a) · \(a) ≡ \(b) = b_{\(index)}",mod:n,work:[(a,a)])
                }
                if b == 0 {
                    let d = gcdTrace(n,a,&out)
                    if d > 1 && d < n { return d }
                    continue
                }
                let f = smooth(b,primes)
                let y = sqrtFloor(b)
                if soughtParity == nil && y*y == b {
                    let membership = f.remainder != 1 ? " ∉ \(smoothSet)" : ""
                    out.write("b_{\(index)} = \(b) = \(y)^{2}\(membership), x ≡ a_{\(index)} ≡ \(a), y = √b_{\(index)} = \(y)",mod:n)
                    if let factor = attempt(a,y,&out) { return factor }
                }
                if f.remainder != 1 {
                    let part = expansion(f.powers,primes)
                    let decomposition = part == "1" ? String(b) : "\(part) · \(f.remainder)"
                    out.write("b_{\(index)} = \(decomposition) ∉ \(smoothSet)",
                              reason:"После деления на все простые из факторной базы остался множитель \(f.remainder) > 1.")
                    continue
                }
                let parity = f.powers.map{$0%2}
                let vector = f.powers.map(String.init).joined(separator:", ")
                let reduced = parity.map(String.init).joined(separator:", ")
                let smoothness = b == 1 ? "b_{\(index)} = 1 (пустое произведение)" : "b_{\(index)} = \(expansion(f.powers,primes)) ∈ \(smoothSet)"
                out.write("\(smoothness), α_{\(index)} = (\(vector)) mod 2 = (\(reduced))")
                if let soughtParity {
                    guard parity == soughtParity else { continue }
                    let current = rows.count
                    rows.append((a,b,f.powers,index))
                    if y*y == b {
                        if let factor = tryRelation([current],&out) { return factor }
                    } else {
                        for previous in 0..<current {
                            try check()
                            if let factor = tryRelation([previous,current],&out) { return factor }
                        }
                    }
                    continue
                }
                if y*y == b && (a == y || a == neg(y,n)) { continue }
                var mask = parity.enumerated().reduce(UInt64(0)){ $0 | ($1.element << $1.offset) }
                var combination: Set<Int> = [rows.count]
                rows.append((a,b,f.powers,index))
                while mask != 0 {
                    let pivot = mask.trailingZeroBitCount
                    guard let row = pivots[pivot] else { pivots[pivot] = (mask,combination); break }
                    mask ^= row.mask
                    combination.formSymmetricDifference(row.combination)
                    out.write("I = {"+combination.sorted().map{String(rows[$0].index)}.joined(separator:", ")+"}, ⊕ α_{i} = ("+primes.indices.map{String((mask >> $0)&1)}.joined(separator:", ")+")",reason:"Складываем строки по модулю 2, чтобы исключить ведущую единицу.")
                }
                if mask == 0 {
                    if y*y != b || combination.count > 1, let factor = tryRelation(combination,&out) { return factor }
                    let previous = dependencies.suffix(5)
                    for flags in 1..<(1 << previous.count) {
                        try check()
                        var union = combination
                        for (i,d) in previous.enumerated() where flags & (1 << i) != 0 { union.formSymmetricDifference(d) }
                        // A failed relation with unit coordinates gives a trivial square root of one.
                        // Test combinations numerically before expanding their full written calculation.
                        let product = union.reduce(UInt64(1)) { Mod64.multiply($0,rows[$1].a,n) }
                        if Mod64.gcd(product,n) == n { continue }
                        var powers = primes.map{_ in UInt64(0)}
                        for row in union { for j in primes.indices { powers[j] += rows[row].powers[j] } }
                        var second: UInt64 = 1
                        for (j,p) in primes.enumerated() { second = Mod64.multiply(second,try Mod64.power(p,powers[j]/2,n,check:check),n) }
                        if product != second && product != neg(second,n), let factor = tryRelation(union,&out) { return factor }
                    }
                    dependencies.append(combination)
                }
            }
            return nil
        }
        var factors: [UInt64] = [], unresolved: [UInt64] = []
        func split(_ n: UInt64, candidates: [DecimalInteger], into out: inout ExamSolution) throws {
            if try Prime64.isPrime(n,check:check) { factors.append(n); out.write("\(n) ∈ ℙ"); return }
            if let d = try find(n,candidates:candidates,into:&out) {
                if n == m && (explicitBase != nil || target != nil) {
                    out.write("\(min(d,n/d)) · \(max(d,n/d)) = \(n)")
                } else {
                    out.write("\(n) : \(d) = \(n/d) ⇒ \(n) = \(d) · \(n/d)")
                }
                try split(d,candidates:[],into:&out)
                try split(n/d,candidates:[],into:&out)
            } else {
                unresolved.append(n)
                if n == m && target != nil {
                    let search = candidates.isEmpty ? "Среди проверенных кандидатов" : "В списке"
                    out.write("\(search) нет нетривиального сравнения квадратов для заданного вектора.")
                } else {
                    out.write("Для \(n) нужны дополнительные пары (a_{i}, b_{i}) или другая база.")
                }
            }
        }
        try split(m,candidates:supplied,into:&out)
        out.answer = "\(m) = "+(factors+unresolved).sorted().map(String.init).joined(separator:" · ")
        if !unresolved.isEmpty { out.answer += " · разложение не завершено" }
        return out
    }

    static func witness(a raw: String, modulus: String, check: () throws -> Void) throws -> ExamSolution {
        let m = try Mod64.modulus(modulus)
        guard m > 3, !m.isMultiple(of: 2) else {
            throw ExamInputError.message("Для теста Эйлера–Якоби нужно нечётное число m > 3.")
        }
        let input = try Mod64.integer(raw, name: "a")
        guard !input.isNegative, let a = UInt64(input.description), a >= 2, a <= m - 2 else {
            throw ExamInputError.message("Основание a должно быть в диапазоне от 2 до \(m - 2).")
        }

        var out = ExamSolution()
        out.answer = "\(a) является свидетелем составности."
        out.write("a = \(a), m = \(m)")
        let comparisonRule = "⟦a¦m⟧_{J} ≡ a^{⟦m − 1¦2⟧}"
        out.write(comparisonRule, mod: m,
                  reason: "Слева записан символ Якоби. По критерию Эйлера сравнение выполнено для простого m. По алгоритму сначала проверяем НОД(a, m). Если он больше 1, записываем делитель и заканчиваем. Если он равен 1, на основном листе сразу считаем степень, как в примере с пары.")

        if Mod64.gcd(m, a) > 1 {
            let d = gcdTrace(m, a, &out)
            out.write("1 < \(d) < \(m) ⇒ \(m) составное",
                      reason: "НОД(a, m) — собственный делитель m. Проверка закончена.")
            return out
        }

        let exponent = (m - 1) / 2
        out.write("\(a)^{⟦\(m) − 1¦2⟧} = \(a)^{⟦\(m - 1)¦2⟧} = \(a)^{\(exponent)}")
        let result = try out.power(a, exponent, m, check: check)
        if result != 1 && result != m - 1 {
            out.write("⟦\(a)¦\(m)⟧_{J} ∈ {−1, 0, 1}")
            out.write("\(result) ≢ −1,   \(result) ≢ 0,   \(result) ≢ 1 ⇒ \(m) составное",
                      mod: m,
                      reason: "Остаток степени не сравним по модулю m ни с одним из возможных значений символа Якоби. По критерию Эйлера для простого m такого расхождения быть не может.")
            return out
        }

        let trace = try LegendreSolver.solve(input,modulus:Natural(m),check:check)
        let symbol = "⟦\(input)¦\(m)⟧_{J}"
        var chain = symbol
        for stage in trace.stages.dropFirst() {
            if let terminal = stage.terminal {
                chain += terminal == -1 ? " = −1" : " = \(terminal)"
                continue
            }
            guard let numerator = stage.numerator, let denominator = stage.denominator else { continue }
            for identity in stage.identities { out.write(identity) }
            let nextSymbol = "⟦\(numerator)¦\(denominator)⟧_{J}"
            let sign = stage.sign == -1 ? "−" : ""
            if let derivation = stage.exponentDerivation, let exponent = stage.factorExponent {
                out.write("⟦\(derivation.symbolicNumerator)¦\(derivation.denominator)⟧ = ⟦\(derivation.numeratorExpression)¦\(derivation.denominator)⟧ = \(exponent)",
                          reason: derivation.rule)
                chain += " = \(sign)(−1)^{\(exponent)} · \(nextSymbol)"
            } else {
                chain += " = " + sign + nextSymbol
            }
        }
        out.write(chain)
        let jacobi: UInt64 = trace.value == -1 ? m - 1 : 1
        let matches = result == jacobi
        let lhs = trace.value == -1 ? "\(symbol) = −1 ≡ \(jacobi)" : "\(symbol) = 1"
        let comparison = matches ? lhs : "\(lhs) ≢ \(result)"
        out.write("\(comparison) ≡ \(a)^{\(exponent)}", mod: m,
                  reason: matches ? "Для этого основания сравнение выполнено. Один пройденный раунд допускает как простое, так и составное m." : "При простом m по критерию Эйлера обе части совпали бы.")
        if matches {
            out.answer = "\(a) является свидетелем простоты."
        }
        return out
    }

    static func triple(a rawA: String, b rawB: String, x rawX: String, y rawY: String, p rawP: String, check: () throws -> Void) throws -> ExamSolution {
        let p = try Mod64.modulus(rawP,prime:true,check:check)
        guard p > 3 else { throw ExamInputError.message("Для формы y² = x³ + ax + b нужен простой модуль p > 3.") }
        func residue(_ raw: String, _ label: String) throws -> UInt64 { try Mod64.residue(Mod64.integer(raw,name:label),p,check:check) }
        let a = try residue(rawA,"a"), b = try residue(rawB,"b"), x = try residue(rawX,"x"), y = try residue(rawY,"y")
        func mul(_ a: UInt64,_ b: UInt64) -> UInt64 { Mod64.multiply(a,b,p) }
        func add(_ a: UInt64,_ b: UInt64) -> UInt64 { Mod64.add(a,b,p) }
        let delta = add(mul(4%p,mul(mul(a,a),a)),mul(27%p,mul(b,b)))
        guard delta != 0 else { throw ExamInputError.message("Получилась вырожденная кривая: 4a³ + 27b² ≡ 0.") }
        guard mul(y,y) == add(add(mul(mul(x,x),x),mul(a,x)),b) else { throw ExamInputError.message("Точка не принадлежит заданной кривой.") }
        typealias Point = (x: UInt64, y: UInt64)
        func exact(_ value: UInt64) -> DecimalInteger { DecimalInteger(Natural(value)) }

        var out = ExamSolution()
        out.write("A = (\(x), \(y)),   y^{2} ≡ x^{3} + \(a)x + \(b)", mod: p)
        if y == 0 {
            out.write("y_{A} ≡ 0 ⇒ −A = A ⇒ 2A = O", mod: p,
                      reason: "Касательная вертикальна. Точка A совпадает со своей противоположной.")
            out.write("3A = 2A + A = O + A = A")
            out.answer = "3A = (\(x), \(y))"
            return out
        }

        // Use the short fraction chain when the reduced numerator divides exactly.
        func slope(
            _ name: String, prefix: String, numerator: DecimalInteger, denominator: DecimalInteger
        ) throws -> (value: UInt64, line: String, reductions: [String]) {
            let n = try Mod64.residue(numerator, p, check: check)
            let d = try Mod64.residue(denominator, p, check: check)
            guard let reciprocal = inverse(d, p) else { throw NumberTheoryError.invariant }
            let value = mul(n, reciprocal)
            let rawFraction = "⟦\(numerator)¦\(denominator)⟧"
            let reducedFraction = "⟦\(n)¦\(d)⟧"
            var line = "\(name) \(prefix) = \(rawFraction)"
            if rawFraction != reducedFraction {
                line += " ≡ \(reducedFraction)"
            }
            if n % d == 0 {
                line += " = \(value)"
            } else {
                let divisible = Natural(value) * Natural(d)
                let k = try (divisible - Natural(n)).divided(by: Natural(p), check: check).quotient
                line += " ≡ ⟦\(n) + \(k) · \(p)¦\(d)⟧ = ⟦\(divisible)¦\(d)⟧ = \(value)"
            }
            var reductions: [String] = []
            if numerator != exact(n) { reductions.append(numerator.description) }
            if denominator != exact(d) { reductions.append(denominator.description) }
            return (value, line, reductions)
        }

        func writeConstant(_ name: String, at point: Point, lambda: UInt64, formula: String = "") -> UInt64 {
            let constant = sub(point.y, mul(lambda, point.x), p)
            let value = exact(point.y) - exact(lambda) * exact(point.x)
            let reduction = value == exact(constant) ? "" : " ≡ \(constant)"
            out.write("C_{\(name)} = \(formula)\(point.y) − \(lambda) · \(point.x) = \(value)\(reduction)",
                      mod: p, work: [(lambda, point.x)], reductions: reduction.isEmpty ? [] : [value.description])
            return constant
        }

        func writeCoordinates(_ name: String, lambda: UInt64, constant: UInt64, xTerms: String, subtractions: [UInt64]) -> Point {
            let square = Natural(lambda) * Natural(lambda)
            let newX = subtractions.reduce(mul(lambda, lambda)) { sub($0, $1, p) }
            let rawX = subtractions.reduce(DecimalInteger(square)) { $0 - exact($1) }
            let newY = neg(add(mul(lambda, newX), constant), p)
            let rawY = (exact(lambda) * exact(newX) + exact(constant)).negated
            let xReduction = rawX == exact(newX) ? "" : " ≡ \(newX)"
            let yReduction = rawY == exact(newY) ? "" : " ≡ \(newY)"
            out.write("x_{\(name)} = \(lambda)^{2} − \(xTerms) = \(rawX)\(xReduction)", mod: p,
                      reductions: xReduction.isEmpty ? [] : [rawX.description])
            out.write("y_{\(name)} = −(\(lambda) · \(newX) + \(constant)) = \(rawY)\(yReduction)",
                      mod: p, work: [(lambda, newX)], reductions: yReduction.isEmpty ? [] : [rawY.description])
            return (newX, newY)
        }

        let tangent = try slope("λ_{2A}", prefix: "≡ ⟦3x_{A}^{2} + a¦2y_{A}⟧ = ⟦3 · \(x)^{2} + \(a)¦2 · \(y)⟧",
                                numerator: exact(3) * exact(x) * exact(x) + exact(a), denominator: exact(2) * exact(y))
        out.write(tangent.line, mod: p, reductions: tangent.reductions)
        let tangentConstant = writeConstant("2A", at: (x, y), lambda: tangent.value, formula: "y_{A} − λ_{2A} · x_{A} = ")
        out.writeSystem([
            "x_{2A} ≡ λ_{2A}^{2} − 2x_{A}",
            "y_{2A} ≡ −(λ_{2A} · x_{2A} + C_{2A})",
        ], mod: p)
        let doubled = writeCoordinates("2A", lambda: tangent.value, constant: tangentConstant,
                                       xTerms: "2 · \(x)", subtractions: [x, x])
        out.write("2A = (\(doubled.x), \(doubled.y))")
        let doubleX = Natural(doubled.x), doubleY = Natural(doubled.y)
        let left = doubleY * doubleY, right = doubleX * doubleX * doubleX + Natural(a) * doubleX + Natural(b)
        let ySquare = mul(doubled.y, doubled.y)
        let checkPrefix = "\(doubled.y)^{2} = \(left)" + (left == Natural(ySquare) ? "" : " ≡ \(ySquare)")
        out.write(checkPrefix + (right == Natural(ySquare) ? "" : " ≡ \(right)") + " ⇒ 2A ∈ E", mod: p,
                  reductions: [left, right].filter { $0 != Natural(ySquare) }.map(\.description))

        out.write("3A = 2A + A")
        if doubled.x == x {
            out.write("x_{2A} ≡ x_{A},   y_{2A} ≡ −y_{A} ⇒ 2A = −A ⇒ 3A = O", mod: p,
                      reason: "Точки имеют одну абсциссу. Если бы 2A = A, то A была бы точкой O, поэтому 2A = −A.")
            out.answer = "3A = O"
            return out
        }

        out.write("λ_{A+B} ≡ ⟦y_{A} − y_{B}¦x_{A} − x_{B}⟧", mod: p,
                  reason: "В общей формуле B = 2A. При подстановке меняем порядок вычитания в числителе и знаменателе одновременно.")
        out.write("C_{A+B} ≡ y_{A} − λ_{A+B} · x_{A}", mod: p)
        out.write("x_{A+B} ≡ λ_{A+B}^{2} − x_{A} − x_{B}", mod: p)
        let secant = try slope("λ_{3A}", prefix: "≡ ⟦\(doubled.y) − \(y)¦\(doubled.x) − \(x)⟧",
                               numerator: exact(doubled.y) - exact(y), denominator: exact(doubled.x) - exact(x))
        out.write(secant.line, mod: p, reductions: secant.reductions)
        let secantConstant = writeConstant("3A", at: doubled, lambda: secant.value)
        let result = writeCoordinates("3A", lambda: secant.value, constant: secantConstant,
                                      xTerms: "\(doubled.x) − \(x)", subtractions: [doubled.x, x])
        out.write("3A = (\(result.x), \(result.y))")
        out.answer = "3A = (\(result.x), \(result.y))"
        return out
    }
}

extension ExamAlgorithms {
    private struct LogRelation {
        let exponent: UInt64
        let value: UInt64
        let powers: [UInt64]
    }

    static func adleman(a rawA: String, b rawB: String, q rawQ: String, bound: String, check: () throws -> Void) throws -> ExamSolution {
        let q = try Mod64.modulus(rawQ,prime:true,check:check), order = q-1
        let a = try Mod64.residue(Mod64.integer(rawA,name:"a"),q,check:check)
        let b = try Mod64.residue(Mod64.integer(rawB,name:"b"),q,check:check)
        guard a != 0, b != 0 else { throw ExamInputError.message("Для алгоритма нужны ненулевые остатки a и b.") }
        var out = ExamSolution()
        out.write("\(a)^{x} ≡ \(b)",mod:q)
        if q == 2 { out.answer = "x ∈ ℤ"; return out }
        let factors = try FactorizationSolver.solve(order,check:check).factors
        out.write("q − 1 = \(q) − 1 = \(order) = " + expansion(factors.map { UInt64($0.exponent) },factors.map { $0.prime }))
        out.write("P_{q}(a) ∣ q − 1, p ∈ ℙ, p ∣ q − 1",
                  reason:"Если порядок a — собственный делитель q − 1, то он делит (q − 1)/p для некоторого простого p ∣ q − 1.")
        for f in factors {
            let e = order/f.prime
            out.write("⟦q − 1¦p⟧ = ⟦\(order)¦\(f.prime)⟧ = \(e)")
            let value = try out.power(a,e,q,check:check)
            guard value != 1 else { throw ExamInputError.message("Основание a должно быть первообразным корнем по модулю q.") }
            out.write("\(a)^{\(e)} ≡ \(value) ≢ 1",mod:q)
        }
        out.write("P_{\(q)}(\(a)) = \(order)")
        let primes = try factorBase(bound,modulus:q,forAdleman:true,into:&out,check:check)
        let names = primes.indices.map{"y_{\($0+1)}"}
        out.write(zip(names,primes).map{"\($0.0) = ind_{\(a)}(\($0.1))"}.joined(separator:", "))
        var shift: UInt64 = 0, shifted = b
        let initial = smooth(b,primes)
        var decomposed = initial
        let maxTrials = min(order,20_000)
        out.write("c_{δ} = (a^{δ}b) mod q = (a · c_{δ−1}) mod q (δ ≥ 1)")
        out.write("c_{0} = b = \(b)")
        repeat {
            try check()
            let previous = shifted
            shift += 1
            shifted = Mod64.multiply(a,previous,q)
            decomposed = smooth(shifted,primes)
            let part = expansion(decomposed.powers,primes)
            let smoothness: String
            if shifted == 1 {
                smoothness = " (пустое произведение)"
            } else if decomposed.remainder == 1 {
                smoothness = (part == String(shifted) ? "" : " = \(part)") + " ∈ S(q, B)"
            } else {
                let factors = part == "1" ? "" : " = \(part) · \(decomposed.remainder)"
                smoothness = factors + " ∉ S(q, B)"
            }
            out.write("c_{\(shift)} ≡ \(a) · \(previous) = \(Natural(a)*Natural(previous)) ≡ \(shifted)" + smoothness,
                      mod:q,work:[(a,previous)])
        } while decomposed.remainder != 1 && shift < maxTrials
        if decomposed.remainder != 1 {
            guard initial.remainder == 1 else {
                throw ExamInputError.message("Гладкое значение aᵟ·b не найдено за \(maxTrials) шагов. Попробуйте увеличить B.")
            }
            shift = 0
            shifted = b
            decomposed = initial
        }
        let shiftedFactors = expansion(decomposed.powers,primes)
        let factorization = shiftedFactors == String(shifted) ? "" : " = \(shiftedFactors)"
        out.write("δ = \(shift), a^{δ}b ≡ \(a)^{\(shift)} · \(b) ≡ \(shifted)" + factorization,mod:q)
        func expression(_ powers: [UInt64]) -> String {
            let terms = zip(powers,names).filter{$0.0 > 0}.map{$0.0 == 1 ? $0.1 : "\($0.0)·\($0.1)"}
            return terms.isEmpty ? "0" : terms.joined(separator:" + ")
        }
        out.write("x + δ ≡ ind_{a}(a^{δ}b) ≡ ind_{a}(c_{δ}) ⇒ x + \(shift) ≡ \(expression(decomposed.powers))",mod:order)
        if shifted == 1 {
            try finishLog(total:0,shift:shift,a:a,b:b,q:q,out:&out,check:check)
            return out
        }
        if primes == [2,3], decomposed.powers[1] == 0,
           let total = try firstFactorLog(a:a,q:q,power:decomposed.powers[0],out:&out,check:check) {
            try finishLog(total:total,shift:shift,a:a,b:b,q:q,out:&out,check:check)
            return out
        }
        // Retain a basis of relation rows modulo each prime divisor of q−1.
        var pivots = factors.map { _ in [Int:[UInt64]]() }
        var relations: [LogRelation] = []
        var value: UInt64 = 1
        for e in 1...maxTrials {
            try check()
            value = Mod64.multiply(value,a,q)
            let f = smooth(value,primes)
            guard f.remainder == 1 else { continue }
            var useful = false
            for (i,factor) in factors.enumerated() {
                let p = factor.prime
                var row = f.powers.map{$0%p}
                for j in primes.indices where row[j] != 0 {
                    if let previous = pivots[i][j] {
                        let c = row[j]
                        for k in j..<primes.count { row[k] = sub(row[k],Mod64.multiply(c,previous[k],p),p) }
                    } else {
                        let u = inverse(row[j],p)!
                        for k in j..<primes.count { row[k] = Mod64.multiply(row[k],u,p) }
                        pivots[i][j] = row
                        useful = true
                        break
                    }
                }
            }
            if useful { relations.append(LogRelation(exponent:e,value:value,powers:f.powers)) }
            if pivots.allSatisfy({$0.count == primes.count}) { break }
        }
        guard pivots.allSatisfy({$0.count == primes.count}) else {
            throw ExamInputError.message("За \(maxTrials) шагов не набралось достаточно независимых гладких соотношений. Попробуйте другую границу B.")
        }
        out.write("a^{j} ≡ ∏ p_{i}^{e_{i}}",mod:q)
        out.write("ind_{a}(a^{j}) ≡ ∑ e_{i} · ind_{a}(p_{i})",mod:order)
        for relation in relations {
            _ = try out.power(a,relation.exponent,q,check:check)
            out.write("\(a)^{\(relation.exponent)} ≡ \(relation.value) = \(expansion(relation.powers,primes))",mod:q)
        }
        out.writeSystem(relations.map { "\(expression($0.powers)) ≡ \($0.exponent)" },mod:order)
        var logs = primes.map{_ in UInt64(0)}
        var combined: UInt64 = 1
        for f in factors {
            try check()
            var local: UInt64 = 1
            for _ in 0..<f.exponent { local *= f.prime }
            out.write("Модуль системы: \(local)")
            var rows = relations.map{ relation in (relation.powers+[relation.exponent]).map{$0%local} }
            out.writeMatrices([ExamMatrix(rows:rows.map { $0.map(String.init) })],mod:local)
            for column in primes.indices {
                try check()
                let previousRows = rows
                guard let pivot = (column..<rows.count).first(where:{rows[$0][column]%f.prime != 0}) else { throw NumberTheoryError.invariant }
                if pivot != column {
                    rows.swapAt(column,pivot)
                    out.write("P_{\(column+1),\(pivot+1)}")
                }
                let unit = inverse(rows[column][column],local)!
                rows[column] = rows[column].map{Mod64.multiply($0,unit,local)}
                if unit != 1 { out.write("M_{\(column+1)}(\(unit))") }
                for j in rows.indices where j != column && rows[j][column] != 0 {
                    let c = rows[j][column]
                    rows[j] = zip(rows[j],rows[column]).map{sub($0.0,Mod64.multiply(c,$0.1,local),local)}
                    out.write("M_{\(j+1),\(column+1)}(−\(c))")
                }
                if pivot != column || unit != 1 || rows != previousRows {
                    out.writeMatrices([ExamMatrix(rows:rows.map { $0.map(String.init) })],mod:local)
                }
            }
            for j in primes.indices {
                let rhs = rows[j].last!
                out.write("\(names[j]) ≡ \(rhs)",mod:local)
                let delta = sub(rhs,logs[j]%local,local)
                let t = Mod64.multiply(delta,inverse(combined%local,local)!,local)
                out.write("\(names[j]) = \(logs[j]) + \(combined)t, \(combined)t ≡ \(delta) ⇒ t ≡ \(t)",mod:local)
                logs[j] += combined*t
            }
            combined *= local
        }
        var total: UInt64 = 0
        for j in primes.indices {
            out.write("\(names[j]) ≡ \(logs[j])",mod:order)
            let result = try out.power(a,logs[j],q,check:check)
            guard result == primes[j] else { throw NumberTheoryError.invariant }
            out.write("\(a)^{\(logs[j])} ≡ \(primes[j])",mod:q)
            total = Mod64.add(total,Mod64.multiply(decomposed.powers[j]%order,logs[j],order),order)
        }
        let substitution = zip(decomposed.powers,logs).filter{$0.0>0}.map{"\($0.0) · \($0.1)"}.joined(separator:" + ")
        out.write("x + \(shift) ≡ \(substitution) ≡ \(total)",mod:order)
        try finishLog(total:total,shift:shift,a:a,b:b,q:q,out:&out,check:check)
        return out
    }

    private static func finishLog(total: UInt64, shift: UInt64, a: UInt64, b: UInt64, q: UInt64,
                                  out: inout ExamSolution, check: () throws -> Void) throws {
        let order = q - 1
        let x = sub(total,shift%order,order)
        out.write("x ≡ \(total) − \(shift) ≡ \(x)",mod:order)
        guard try Mod64.power(a,x,q,check:check) == b else { throw NumberTheoryError.invariant }
        out.answer = "x ≡ \(x) (mod \(order))"
    }

    // When the shifted residue is a power of 2, eliminate y₂ and solve only for indₐ(2).
    private static func firstFactorLog(a: UInt64, q: UInt64, power: UInt64, out: inout ExamSolution,
                                       check: () throws -> Void) throws -> UInt64? {
        let order = q - 1
        let cap = min(order - 1, 512)
        var two: UInt64 = 1, generator: UInt64 = 1
        var relationTwo: LogRelation?, relationA: LogRelation?
        for e in 1...cap {
            try check()
            if relationTwo == nil {
                two = Mod64.multiply(two,2,q)
                let f = smooth(two,[2,3])
                if f.remainder == 1 && f.powers[0] == 0 && f.powers[1] > 0 {
                    relationTwo = LogRelation(exponent:e,value:two,powers:f.powers)
                }
            }
            if relationA == nil {
                generator = Mod64.multiply(generator,a,q)
                let f = smooth(generator,[2,3])
                if f.remainder == 1 && f.powers[1] > 0 {
                    relationA = LogRelation(exponent:e,value:generator,powers:f.powers)
                }
            }
            if relationTwo != nil && relationA != nil { break }
        }
        guard let r = relationTwo, let s = relationA else { return nil }
        let u = r.exponent, v = r.powers[1], e = s.exponent, c1 = s.powers[0], c2 = s.powers[1]
        let coefficient = c1*v + c2*u, rhs = v*e
        let d = Mod64.gcd(coefficient,order), modulus = order/d
        guard d <= 16, modulus > 1, rhs % d == 0, let inv = inverse(coefficient/d,modulus) else { return nil }
        let y = Mod64.multiply(rhs/d,inv,modulus)
        _ = try out.power(2,u,q,check:check)
        out.write("2^{\(u)} ≡ \(r.value) = 3^{\(v)}",mod:q)
        out.write("\(u) ind_{a}(2) ≡ \(v) ind_{a}(3) ⇒ \(u)y_{1} ≡ \(v)y_{2}",mod:order)
        _ = try out.power(a,e,q,check:check)
        out.write("\(a)^{\(e)} ≡ \(s.value) = \(expansion(s.powers,[2,3]))",mod:q)
        let secondTerm = c2 == 1 ? "y_{2}" : "\(c2)y_{2}"
        let left = c1 == 0 ? secondTerm : "\(c1 == 1 ? "" : String(c1))y_{1} + \(secondTerm)"
        let negativeTerm = v == 1 ? "y_{2}" : "\(v)y_{2}"
        out.writeSystem(["\(u)y_{1} − \(negativeTerm) ≡ 0", "\(left) ≡ \(e)"],mod:order)
        let top = [String(u), "−\(v)", "0"]
        let bottom = [String(c1), String(c2), String(e)]
        var matrices = [ExamMatrix(rows:[top,bottom])]
        if c2 == 1, c1 > 0, u % c1 == 0 {
            let k = u/c1
            let eliminated = ["0", "−\(v+k)", "−\(k*e)"]
            let scaled = [String(coefficient), String(v+k), String((v+k)*e)]
            matrices.append(ExamMatrix(rows:[bottom,top],operation:"P_{1,2}"))
            matrices.append(ExamMatrix(rows:[bottom,eliminated],operation:"M_{2,1}(−\(k))"))
            matrices.append(ExamMatrix(rows:[scaled,eliminated],operation:"M_{1}(\(v+k))",
                                       implies:Mod64.gcd(v+k,order) != 1))
            matrices.append(ExamMatrix(rows:[[String(coefficient),"0",String(rhs)],eliminated],
                                       operation:"M_{1,2}(1)"))
            out.writeMatrices(matrices,mod:order)
            out.writeSystem(["\(coefficient)y_{1} ≡ \(rhs)", "−\(v+k)y_{2} ≡ −\(k*e)"],mod:order)
        } else {
            let addition = "M_{1,2}(\(v))"
            let operation = c2 == 1 ? addition : "M_{1}(\(c2)), \(addition)"
            matrices.append(ExamMatrix(rows:[[String(coefficient),"0",String(rhs)],bottom],
                                       operation:operation,implies:Mod64.gcd(c2,order) != 1))
            out.writeMatrices(matrices,mod:order)
        }
        out.write("\(coefficient)y_{1} ≡ \(rhs)",mod:order)
        out.write("d = НОД(\(coefficient), \(order)) = \(d), \(d) ∣ \(rhs), ⟦\(order)¦\(d)⟧ = \(modulus)")
        out.write("⟦\(coefficient)¦\(d)⟧y_{1} ≡ ⟦\(rhs)¦\(d)⟧ ⇒ \(coefficient/d)y_{1} ≡ \(rhs/d)",mod:modulus)
        out.write("(\(coefficient/d))^{−1} ≡ \(inv), \(coefficient/d) · \(inv) = \(Natural(coefficient/d)*Natural(inv)) ≡ 1",mod:modulus,work:[(coefficient/d,inv)])
        out.write("y_{1} ≡ \(rhs/d) · (\(coefficient/d))^{−1} ≡ \(rhs/d) · \(inv) = \(Natural(rhs/d)*Natural(inv)) ≡ \(y)",mod:modulus,work:[(rhs/d,inv)])
        let candidates = (0..<d).map { y + modulus * $0 }
        out.write("y_{1} = \(y) + \(modulus)t ⇒ y_{1} mod \(order) ∈ {" + candidates.map(String.init).joined(separator:", ") + "}")
        var log: UInt64?
        for candidate in candidates {
            let value = try out.power(a,candidate,q,check:check)
            out.write("\(a)^{\(candidate)} ≡ \(value)" + (value == 2 ? "" : " ≢ 2"),mod:q)
            if value == 2 {
                log = candidate
                break
            }
        }
        guard let log else { throw NumberTheoryError.invariant }
        out.write("y_{1} ≡ \(log)",mod:order,reason:"Так как a — первообразный корень, индекс 2 единственен по модулю q − 1.")
        let total = Mod64.multiply(power,log,order)
        out.write("x + δ ≡ \(power)y_{1} ≡ \(power) · \(log) ≡ \(total)",mod:order,work:[(power,log)])
        return total
    }
}
