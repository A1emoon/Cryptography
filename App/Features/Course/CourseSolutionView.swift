import SwiftUI

struct CourseSolutionView:View {
    let result:CourseResult
    var body:some View {
        switch result {
        case .doubling(let s):CourseDoublingSolution(s:s)
        case .division(let s):CourseDivisionSolution(s:s)
        case .modular(let s):CourseModularSolution(s:s)
        case .polynomial(let s):CoursePolynomialSolution(s:s)
        case .polynomialInverse(let s):CoursePolynomialInverseSolution(s:s)
        case .order(let s):CourseOrderSolution(s:s)
        case .tonelli(let s):CourseTonelliSolution(s:s)
        case .exam(let s): ExamWrittenSolution(solution:s)
        }
    }
}
private struct CourseDoublingSolution:View {
    let s:DoublingSolution
    var body:some View {
        StudyLine(id:"doublingCondition",atoms:[.text(s.expression)],reason:StudyReason(title:"Условие",text:"Вычисляем остаток произведения a и b по положительному модулю m. Знаки обрабатываем после вычисления произведения модулей чисел.",references:["doubling-correct"]))
        StudyAnnotated(id:"conversionA",reason:StudyReason(title:"Двоичные цифры",text:"Делим на два со сдвигом вправо. Под каждым числом записываем его младший бит; читаем биты справа налево.",references:["binary"])) {NotebookBinaryConversion(conversion:s.conversionA)}
        StudyAnnotated(id:"conversionB",reason:StudyReason(title:"Выбор множителя",text:s.selectionExplanation,references:["doubling-count"])) {NotebookBinaryConversion(conversion:s.conversionB)}
        StudyLine(id:"doublingSelection",atoms:[.text("w₂(\(s.a.magnitude)) = \(s.conversionA.ones),"),.text("w₂(\(s.b.magnitude)) = \(s.conversionB.ones)"),.text("⇒"),.text("A = \(s.selectedConversion.number), B = \(s.originalAddend)")],reason:StudyReason(title:"Меньше ненулевых сложений",text:s.selectionExplanation,references:["doubling-count"]))
        if let table=s.preparation {StudyLine(id:"doublingPreparation",atoms:[.text("B = \(s.originalAddend) ≡ \(table.answer) (mod \(s.modulus))")],reason:StudyReason(title:"Подготовка слагаемого",text:"Базовое слагаемое приводим по модулю до основной таблицы. Само нахождение остатка выполняем в другом месте; ↗ раскрывает удвоение–сложение с единицей.",references:["doubling-correct"]),works:[0:.product(s.originalAddend.description,"1",s.modulus.description)])}
        if let table=s.table {StudyAnnotated(id:"doublingTable",reason:StudyReason(title:"Таблица удвоения–сложения",text:"Верхняя строка: B либо 0 согласно битам выбранного множителя, от старшего к младшему. Нижняя строка: удвоить предыдущий остаток, привести, прибавить верхнюю ячейку, привести. В первом столбце сверху пусто, снизу 2. Все вычитания и сложения записаны в ячейках.",references:["doubling-correct"])) {NotebookIntegerTable(table:table)}}
        if let correction=s.signCorrection {StudyLine(id:"doublingSign",atoms:[.text(correction.expression)],reason:StudyReason(title:"Знак произведения",text:"Отрицательный результат приводим к представителю от 0 до m−1. Нулевой остаток остаётся нулём.",references:["remainder"]))}
    }
}
private struct CourseDivisionSolution:View {
    let s:BinaryDivisionSolution
    private func sum(_ i:Int)->String{s.steps.prefix(i+1).map{PowerNotation.two($0.chosen.id)}.joined(separator:" + ")}
    var body:some View {
        StudyLine(id:"divisionCondition",atoms:[.text("\(s.a) = \(s.b) · q + r,"),.text("0 ≤ r < \(s.b.magnitude)")],reason:StudyReason(title:"Деление с остатком",text:"a — делимое, b — ненулевой делитель, q — целое частное, r — неотрицательный остаток. Сначала делим модули чисел; затем корректируем знаки.",references:["euclidean-division"]))
        if !s.dividendLength.number.isZero {
            StudyLine(id:"divisionLengths",atoms:[.text("l₂(\(s.dividendLength.number)) = \(s.dividendLength.length),"),.text("l₂(\(s.divisorLength.number)) = \(s.divisorLength.length)")],reason:StudyReason(title:"Двоичные длины",text:"Для положительного N длина l₂(N) определяется неравенствами 2^(l₂(N)−1) ≤ N < 2^l₂(N). Разность длин даёт два возможных сдвига: l и l−1.",equations:["\(PowerNotation.two(s.dividendLength.length-1)) ≤ \(s.dividendLength.number) < \(PowerNotation.two(s.dividendLength.length))","\(PowerNotation.two(s.divisorLength.length-1)) ≤ \(s.divisorLength.number) < \(PowerNotation.two(s.divisorLength.length))"],references:["binary-length","binary-division-step"]))
            if let first=s.steps.first {
                StudyLine(id:"divisionDifference",atoms:[.text("l = \(first.before.length) − \(s.divisorLength.length) = \(first.lengthDifference)"),.text(first.lengthDifference>0 ? "; l−1 = \(first.lengthDifference-1)":"")],reason:StudyReason(title:"Выбор сдвига",text:"Берём l — разность двоичных длин. Если делитель, сдвинутый на l битов, не помещается в остаток, используем l−1.",references:["binary-division-step"]))
                StudyAnnotated(id:"divisionShifts",reason:StudyReason(title:"Сдвиги влево",text:"Каждая стрелка << сдвигает делитель влево на один бит. Над стрелкой — накопленный сдвиг. Останавливаемся на последнем числе, не превосходящем делимое.",references:["binary-division-step"])) {
                    ScrollView(.horizontal){HStack(spacing:9){ForEach(s.shifts.filter{$0.multiple<=s.a.magnitude}){shift in
                        if shift.id>0 {VStack(spacing:1){Text(String(shift.id)).font(.caption2);Text("<<").font(.caption);MathText(text:"→")}}
                        MathText(text:shift.multiple.description)
                    }}.fixedSize().padding(.vertical,8)}
                }
                StudyLine(id:"divisionStart",atoms:[.floorFraction(s.a.magnitude.description,s.b.magnitude.description)],reason:StudyReason(title:"Целая часть",text:"Квадратные скобки обозначают целую часть частного. Вычитаем подходящую степень двойки, умноженную на делитель; ту же степень добавляем к частному.",references:["binary-division-step"]))
                ForEach(s.steps){step in
                    StudyLine(id:"divisionStep_\(step.id)",atoms:[.text("="),.floorFraction("\(step.before.number) − \(PowerNotation.two(step.chosen.id)) · \(s.b.magnitude)",s.b.magnitude.description),.text("+ \(sum(step.id))"),.text("="),.floorFraction(step.after.description,s.b.magnitude.description),.text("+ \(sum(step.id))")],reason:StudyReason(title:"Вычитание сдвинутого делителя",text:"Для текущего остатка разность длин l = \(step.before.length)−\(s.divisorLength.length) = \(step.lengthDifference). Выбран сдвиг \(step.chosen.id). После вычитания остаётся \(step.after). Когда остаток меньше делителя, целая часть оставшейся дроби равна 0.",references:["binary-division-step"]))
                }
            }
            if let last=s.steps.last {
                StudyLine(id:"divisionQuotient",atoms:[.text("= 0 + \(sum(last.id))"),.text("="),.text(s.magnitudeQuotient.description)],reason:StudyReason(title:"Завершение деления",text:"Остаток меньше делителя, поэтому целая часть последней дроби равна нулю. Складываем выбранные степени двойки и получаем частное для модулей входных чисел.",references:["binary-division-step"]))
            }
            if s.needsRemainderCorrection {StudyLine(id:"divisionSign",atoms:[.text("r = \(s.b.magnitude) − \(s.magnitudeRemainder) = \(s.remainder);"),.text("q = \(s.quotient)")],reason:StudyReason(title:"Отрицательное делимое",text:"Евклидов остаток должен быть неотрицательным. При отрицательном делимом и ненулевом остатке меняем r на |b|−r и увеличиваем модуль частного на 1; знак частного определяется знаками a и b.",references:["euclidean-division"]))}
        }
    }
}
private struct CourseModularSolution:View {
    let s:ModularSolution
    var body:some View {
        StudyLine(id:"modularCondition",atoms:s.isDivision ? [.text("\(s.input) · x ≡ \(s.numerator!) (mod \(s.modulus))")] : [.text("\(s.input) · x ≡ 1 (mod \(s.modulus))")],reason:StudyReason(title:s.isDivision ? "Деление по модулю":"Обращение по модулю",text:s.isDivision ? "Ищем x для знаменателя v, числителя u и модуля m: vx ≡ u. Если знаменатель обратим, решение единственно по m. Прямой метод собирает числитель в третьей строке.":"Ищем обратный элемент к a по m. Он существует ровно при НОД(a,m)=1.",references:["inverse-exists"]))
        if s.input != DecimalInteger(s.a) {StudyLine(id:"modularReduce",atoms:[.text("\(s.input) ≡ \(s.a) (mod \(s.modulus))")],reason:StudyReason(title:"Представитель остатка",text:"Заменяем исходное число равным ему по модулю представителем. Само нахождение остатка раскрывается отдельно.",references:["congruence"]),works:[0:.product(s.input.description,"1",s.modulus.description)])}
        if let n=s.numerator,n != DecimalInteger(s.target) {MathLine("\(n) ≡ \(s.target) (mod \(s.modulus))")}
        if s.result == nil {
            StudyLine(id:"modularNoInverse",atoms:[.text("НОД(\(s.a), \(s.modulus)) = \(s.gcdTrace.gcd) ≠ 1")],reason:StudyReason(title:"Обратного нет",text:s.conclusion.joined(separator:"\n"),equations:s.gcdTrace.lines,references:["inverse-exists"]))
        }else{
            #if os(watchOS)
            HStack(alignment: .center, spacing: 10) {
                ForEach(s.frames) { f in
                    StudyAnnotated(id: "modularFrame_\(f.id)", reason: StudyReason(title: "Преобразование строк", text: f.explanation, equations: f.arithmetic, references: ["binary-invariant"])) {
                        HStack(spacing: 10) {
                            if f.action != .initial {
                                VStack(spacing: 2) {
                                    if f.action == .adjust && !s.usesExactRows { MathText(text: s.modulus.description) }
                                    else { TransformationLabel(operation: f.operation).fixedSize().frame(minHeight: 54) }
                                    MathText(text: f.action == .adjust && !s.usesExactRows ? "≡" : "∼")
                                }
                            }
                            VStack(alignment: .leading, spacing: 5) {
                                NotebookMatrix(rows: s.method == .powerMatrix && f.action != .initial ? Array(f.rows.prefix(1)) : f.rows, powers: s.method == .powerMatrix)
                                if let remaining = f.remaining { MathText(text: "≤ \(remaining)").padding(.vertical, 4) }
                            }
                        }.fixedSize().padding(.vertical, 10)
                    }.fixedSize()
                }
            }.courseMathRow().accessibilityIdentifier("modularMatrixChain")
            #else
            ForEach(s.frames){f in
                StudyAnnotated(id:"modularFrame_\(f.id)",reason:StudyReason(title:"Преобразование строк",text:f.explanation,equations:f.arithmetic,references:["binary-invariant"])) {
                    ScrollView(.horizontal){
                        HStack(alignment:.center,spacing:10){
                            if f.action != .initial {
                                VStack(spacing:2){
                                    if f.action == .adjust && !s.usesExactRows {MathText(text:s.modulus.description)}
                                    else{TransformationLabel(operation:f.operation).frame(width:110,height:54)}
                                    MathText(text:f.action == .adjust && !s.usesExactRows ? "≡":"∼")
                                }.frame(width:110)
                            }
                            VStack(alignment:.leading,spacing:5){
                                NotebookMatrix(rows:s.method == .powerMatrix && f.action != .initial ? Array(f.rows.prefix(1)):f.rows,powers:s.method == .powerMatrix)
                                if let remaining=f.remaining{MathText(text:"≤ \(remaining)").padding(.vertical,4)}
                            }
                        }.fixedSize().padding(.vertical,10)
                    }
                }
            }
            #endif
            ForEach(s.lifts){l in
                StudyLine(id:"modularLift_\(l.id)",atoms:[.text("\(s.a) · \(l.previous) ≡ \(l.residue) (mod \(l.modulus))"),.text("⇒"),.text("\(s.a)⁻¹ ≡ \(l.previous) + \(l.addition) ≡ \(l.result) (mod \(l.modulus))")],reason:StudyReason(title:"Подъём обратного",text:"Увеличиваем степень двойки в модуле. При необходимости прибавляем половину нового модуля к предыдущему обратному; это исправляет ровно старший бит остатка.",equations:l.verification,references:["inverse-lift"]),works:[0:.product(s.a.description,l.previous.description,l.modulus.description)])
            }
            if let inverse=s.inverse {StudyLine(id:"modularInverse",atoms:[.text("\(s.a)⁻¹ ≡ \(inverse) (mod \(s.modulus))")],reason:StudyReason(title:"Коэффициент при a",text:"В строке с единицей левый коэффициент при a и есть обратный элемент. Отрицательный коэффициент приводим по модулю.",references:["binary-invariant"]))}
            if s.multiplication != nil,let inverse=s.inverse,let result=s.result {
                StudyLine(id:"modularProduct",atoms:[.text("x ≡"),.text("\(s.target) · \(inverse)"),.text("≡"),.text("\(result) (mod \(s.modulus))")],reason:StudyReason(title:"Умножение на обратный",text:"Умножаем числитель на обратный знаменатель. Подробная таблица открывается по ↗.",references:["inverse-exists"]),works:[1:.product(s.target.description,inverse.description,s.modulus.description)])
            }
        }
    }
}
private struct CoursePolynomialSolution:View {
    let s:PolynomialSolution
    var body:some View {
        StudyLine(id:"polynomialCondition",atoms:[.text("R(α) ≡ A(α) · B(α)"),.text("(mod (M(α), \(s.p)))")],reason:StudyReason(title:"Произведение многочленов",text:"A и B — множители; M — многочлен-модуль со старшим коэффициентом 1; p — модуль коэффициентов. Векторы записаны от старшего коэффициента к свободному члену.",references:["polynomial","polynomial-modulus","polynomial-horner"]))
        ForEach([s.a,s.b,s.m],id:\.name){input in
            StudyLine(id:"polynomialInput_\(input.name)",atoms:[.text("\(input.name) = \(input.polynomial.formula)"),.text("="),.text(input.polynomial.vector())],reason:StudyReason(title:"Коэффициенты многочлена",text:"Коэффициенты приводим по p. Нули сохраняют пропущенные степени.",equations:input.reductions,references:["coefficient"]))
        }
        StudyLine(id:"polynomialSelection",atoms:[.text("w(A) = \(s.a.polynomial.weight), w(B) = \(s.b.polynomial.weight)"),.text("⇒"),.text("\(s.multiplierName) · \(s.baseName)")],reason:StudyReason(title:"Выбор множителя",text:s.selection,references:["horner"]))
        if !s.preparation.isEmpty {StudyLine(id:"polynomialPrepare",atoms:[.text("\(s.baseName) ≡ \(s.base.vector()) (mod M, \(s.p))")],reason:StudyReason(title:"Приведение базового многочлена",text:"Вычитаем подходящие сдвиги M, пока степень не станет меньше deg M. Согласуем старший коэффициент; коэффициенты считаем по p.",references:["polynomial-division"]),works:[0:.equations("Приведение многочлена",s.preparation.flatMap{[$0.rawVector,$0.reducedVector]})])}
        StudyAnnotated(id:"polynomialTable",reason:StudyReason(title:"Схема Горнера",text:"В верхней строке aᵢB. Снизу умножаем предыдущий остаток на α, приводим по M, складываем с верхней ячейкой и снова приводим. Умножение на α — сдвиг вектора с добавлением нуля справа. Коэффициенты считаем по p.",references:["polynomial-horner"])) {NotebookPolynomialTable(solution:s)}
    }
}
private struct CoursePolynomialInverseSolution:View {
    let s:PolynomialInverseSolution
    var body:some View {
        StudyLine(id:"polynomialInverseCondition",atoms:[.text("A = \(s.a.vector()),"),.text("M = \(s.m.vector()), p = \(s.p);"),.text("A · X ≡ 1 (mod M, p)")],reason:StudyReason(title:"Обращение многочлена",text:"Ищем многочлен X, произведение которого с A даёт остаток 1 при делении на M над полем коэффициентов по простому p. Модуль нормирован умножением на обратный старший коэффициент; это не меняет сравнение.",references:["polynomial-inverse-exists"]))
        if s.preparation.dividend != s.preparation.remainder {StudyLine(id:"polyInversePreparation",atoms:[.text("A ≡ \(s.preparation.remainder.vector()) (mod M, \(s.p))")],reason:StudyReason(title:"Начальный остаток",text:"Сначала приводим A по M.",references:["polynomial-division"]),works:[0:.polynomialDivision(s.preparation,s.p)])}
        #if os(watchOS)
        HStack(alignment: .center, spacing: 10) {
            ForEach(s.frames) { f in
                StudyAnnotated(id: "polyInverseFrame_\(f.id)", reason: StudyReason(title: "Преобразование строк многочленов", text: f.explanation, references: ["polynomial-binary"])) {
                    HStack(spacing: 10) {
                        if !f.operation.isEmpty {
                            VStack(spacing: 2) {
                                TransformationLabel(operation: f.operation).fixedSize().frame(minHeight: 54)
                                MathText(text: "∼")
                            }
                        }
                        Grid(alignment: .trailing, horizontalSpacing: 18, verticalSpacing: 12) {
                            ForEach(f.rows.indices, id: \.self) { i in
                                GridRow { MathText(text: f.rows[i].value.vector()); Divider().frame(height: 28); MathText(text: f.rows[i].coefficient.vector()) }
                            }
                        }.fixedSize().padding(16)
                            .overlay(alignment: .leading) { MatrixBracket(right: false).stroke(lineWidth: 1.3).frame(width: 8) }
                            .overlay(alignment: .trailing) { MatrixBracket(right: true).stroke(lineWidth: 1.3).frame(width: 8) }
                    }.fixedSize().padding(.vertical, 5)
                }.fixedSize()
            }
        }.courseMathRow().accessibilityIdentifier("polynomialMatrixChain")
        #else
        ForEach(s.frames){f in
            StudyAnnotated(id:"polyInverseFrame_\(f.id)",reason:StudyReason(title:"Преобразование строк многочленов",text:f.explanation,references:["polynomial-binary"])) {
                VStack(alignment:.leading,spacing:8){
                    if !f.operation.isEmpty {TransformationLabel(operation:f.operation).frame(width:180,height:54).padding(.vertical,4)}
                    ScrollView(.horizontal){Grid(alignment:.trailing,horizontalSpacing:18,verticalSpacing:12){ForEach(f.rows.indices,id:\.self){i in GridRow{MathText(text:f.rows[i].value.vector());Divider().frame(height:28);MathText(text:f.rows[i].coefficient.vector())}}}.fixedSize().padding(16).overlay(alignment:.leading){MatrixBracket(right:false).stroke(lineWidth:1.3).frame(width:8)}.overlay(alignment:.trailing){MatrixBracket(right:true).stroke(lineWidth:1.3).frame(width:8)}.padding(.vertical,5)}
                }
            }
        }
        #endif
        if let inverse=s.inverse {
            StudyLine(id:"polyInverseResult",atoms:[.text("A⁻¹ ≡ \(inverse.vector()) (mod M, \(s.p))")],reason:StudyReason(title:"Нормировка последней строки",text:"В последней строке слева ненулевая константа d. Делим правый коэффициент на d в поле по p и приводим по M. Получаем коэффициент при A в равенстве 1.",references:["polynomial-inverse-exists"]))
            StudyLine(id:"polyInverseCheck",atoms:[.text("\(s.a.vector()) · \(inverse.vector())"),.text("≡"),.text("1 (mod M, \(s.p))")],reason:StudyReason(title:"Проверка",text:"Произведение исходного многочлена и найденного обратного должно иметь остаток 1.",references:["polynomial-inverse"]),works:[0:.polynomialProduct(s.a.vector(),inverse.vector(),s.m.vector(),s.p.description)])
        }else{StudyLine(id:"polyInverseMissing",atoms:[.text("НОД(A, M) = \(s.gcd.formula) ≠ 1")],reason:StudyReason(title:"Обратного нет",text:"Неконстантный общий делитель не позволяет получить 1 как линейную комбинацию A и M.",references:["polynomial-inverse-exists"]))}
    }
}
private struct CourseOrderSolution: View {
    let s: OrderSolution
    var body: some View {
        ForEach(s.writing) { line in CourseOrderLine(line:line) }
    }
}
private struct CourseOrderLine: View {
    let line: OrderLectureLine
    @State private var expanded = false
    var body: some View {
        VStack(alignment:.leading,spacing:6) {
            StudyLine(id:line.id,atoms:line.atoms.map(atom),reason:StudyReason(title:"Почему эта строка верна",text:line.explanation,references:line.references),works:line.products.mapValues { product in
                func factor(_ n: UInt64) -> String { n > product.modulus/2 ? "−\(product.modulus-n)" : String(n) }
                let first = line.atoms.first
                let isOriginalSquare: Bool = { if case .rich(let text) = first { return text == "\(product.a)^{2}" }; return false }()
                return .product(isOriginalSquare ? String(product.a) : factor(product.a),isOriginalSquare ? String(product.b) : factor(product.b),String(product.modulus))
            },singleRow:true)
            if let detail=line.detail {
                Button { expanded.toggle() } label: {
                    HStack(spacing:6) {
                        Image(systemName:expanded ? "chevron.down" : "chevron.right").font(.caption2)
                        Text(detail.title).font(.footnote).fixedSize(horizontal:false,vertical:true)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,5).contentShape(Rectangle())
                }.buttonStyle(.plain).foregroundStyle(AppStyle.accent)
                    .accessibilityIdentifier(line.id+"_explanation")
                    .accessibilityValue(expanded ? "Развернуто" : "Свернуто")
                if expanded {
                    VStack(alignment:.leading,spacing:12) {
                        ForEach(detail.blocks.indices,id:\.self) { i in
                            switch detail.blocks[i] {
                            case .text(let text): DefinitionMathText(text:text,size:AppStyle.isWatch ? 14 : 16)
                            case .formula(let atoms): StudentFormulaView(atoms:atoms.map(atom))
                            }
                        }
                        ReferenceLinks(ids:detail.references,prefix:line.id+"_detailReference_")
                    }.padding(.leading,8).accessibilityElement(children:.contain)
                        .accessibilityIdentifier(line.id+"_explanationContent")
                }
            }
        }
    }
    private func atom(_ atom: OrderLectureAtom) -> StudentMathAtom {
        switch atom {
        case .rich(let value): .rich(value)
        case .congruence(let modulus,let unequal): .congruence(String(modulus),unequal:unequal)
        case .fraction(let a,let b): .fraction(a,b)
        }
    }
}


private struct ExamWrittenSolution: View {
    let solution: ExamSolution
    var body: some View {
        ForEach(solution.lines.indices, id: \.self) { index in
            let line = solution.lines[index]
            if line.isSystem {
                ReferencePaperSystemView(rows: line.text.split(separator:"\n").map {
                    paperAtoms(atoms(for:ExamLine(text:String($0),modulus:line.modulus)))
                },identifier:index == solution.lines.firstIndex(where:{ $0.isSystem }) ? "examSystem" : "examReducedSystem")
            } else if let modulus = line.modulus, !line.matrices.isEmpty {
                ExamMatrixChain(matrices:line.matrices,modulus:modulus,identifier:"examMatrix_\(index)")
            } else {
                writtenLine(line,index:index)
            }
        }
    }

    private func writtenLine(_ line: ExamLine, index: Int) -> some View {
        let atoms = atoms(for:line)
        var works = line.products.reduce(into: [Int: StudyWork]()) { links, product in
            let expression = "\(product.a) · \(product.b)"
            if let position = atoms.indices.first(where:{ links[$0] == nil && atoms[$0].spoken == expression }) {
                links[position] = .product(String(product.a),String(product.b),String(product.modulus))
            }
        }
        if let modulus = line.modulus {
            var pending = Set(line.reductions)
            for (position, atom) in atoms.enumerated() where works[position] == nil && !pending.isEmpty {
                let values: [String]
                if case .fraction(let numerator, let denominator) = atom {
                    values = [numerator, denominator]
                } else {
                    values = [atom.spoken]
                }
                let targets = values.filter { pending.remove($0) != nil }
                if !targets.isEmpty {
                    works[position] = .reductions(targets, modulus: String(modulus))
                }
            }
        }
        return Group {
            if works.isEmpty && line.reason.isEmpty {
                ReferencePaperFormulaView(formula:paperAtoms(atoms),identifier:"examLine_\(index)")
            } else {
                StudyLine(id:"examLine_\(index)",atoms:atoms,reason:StudyReason(title:"Обоснование перехода",
                    text:line.reason.isEmpty ? "Таблица ↗ показывает вычисление произведения по указанному модулю." : line.reason),
                    works:works,singleRow:true)
            }
        }
    }

    private func paperAtoms(_ atoms: [StudentMathAtom]) -> [ReferenceAtom] {
        atoms.map { atom in
            switch atom {
            case .congruence(let m,let unequal): ReferenceAtom(kind:"congruence",a:m,b:unequal ? "≢" : "≡",c:"")
            case .fraction(let a,let b): ReferenceAtom(kind:"fraction",a:a,b:b,c:"")
            case .symbol(let a,let b): ReferenceAtom(kind:"symbol",a:a,b:b,c:"")
            case .fractionPower(let base, let a, let b): ReferenceAtom(kind:"fractionPower",a:base,b:a,c:b)
            default: ReferenceAtom(kind:"text",a:atom.spoken,b:"",c:"")
            }
        }
    }

    private func atoms(for line: ExamLine) -> [StudentMathAtom] {
        var atoms: [StudentMathAtom] = []
        var fragment = ""
        func flush() {
            let text = fragment.trimmingCharacters(in:.whitespaces)
            if !text.isEmpty { atoms.append(.rich(text)) }
            fragment = ""
        }
        let expressions = line.products.map{"\($0.a) · \($0.b)"} + line.reductions
        // A fraction inside a power is written as base^{⟦numerator¦denominator⟧}.
        func fractionPowerBase() -> String? {
            guard fragment.hasSuffix("^{") else { return nil }
            let prefix = fragment.dropLast(2)
            let base = prefix.reversed().prefix { $0.isNumber || $0.isLetter }.reversed()
            guard !base.isEmpty else { return nil }
            fragment = String(prefix.dropLast(base.count))
            return String(base)
        }
        var index = line.text.startIndex
        while index < line.text.endIndex {
            let char = line.text[index]
            if char == "⟦", let closing = line.text[index...].firstIndex(of:"⟧") {
                let contents = line.text[line.text.index(after:index)..<closing].split(separator:"¦",maxSplits:1)
                if contents.count == 2 {
                    index = line.text.index(after:closing)
                    if index < line.text.endIndex, line.text[index] == "}", let base = fractionPowerBase() {
                        flush()
                        atoms.append(.fractionPower(base,String(contents[0]),String(contents[1])))
                        index = line.text.index(after:index)
                        continue
                    }
                    flush()
                    let jacobi = line.text[index...].hasPrefix("_{J}")
                    atoms.append(jacobi ? .symbol(String(contents[0]),String(contents[1])) : .fraction(String(contents[0]),String(contents[1])))
                    if jacobi {
                        index = line.text.index(index, offsetBy: "_{J}".count)
                    }
                    continue
                }
            }
            if let modulus = line.modulus, char == "≡" || char == "≢" {
                flush(); atoms.append(.congruence(String(modulus),unequal:char=="≢"))
            } else if let expression = expressions.first(where: {
                guard line.text[index...].hasPrefix($0),
                      index == line.text.startIndex || !line.text[line.text.index(before:index)].isNumber else { return false }
                let end = line.text.index(index,offsetBy:$0.count)
                return end == line.text.endIndex || !line.text[end].isNumber
            }) {
                flush(); atoms.append(.rich(expression))
                index = line.text.index(index,offsetBy:expression.count)
                continue
            } else { fragment.append(char) }
            index = line.text.index(after:index)
        }
        flush()
        return atoms
    }
}
private struct ExamMatrixChain: View {
    let matrices: [ExamMatrix]
    let modulus: UInt64
    let identifier: String

    var body: some View {
        VStack(alignment:.leading,spacing:4) {
            DefinitionMathText(text:"mod \(modulus)",size:AppStyle.referenceFontSize*0.68)
            ScrollView(.horizontal) {
                HStack(spacing:8) {
                    ForEach(matrices.indices,id:\.self) { index in
                        let step = matrices[index]
                        if !step.operation.isEmpty {
                            VStack(spacing:0) {
                                DefinitionMathText(text:step.operation,size:AppStyle.referenceFontSize*0.72)
                                DefinitionMathText(text:step.implies ? "⇒" : "→")
                            }
                            .accessibilityIdentifier("\(identifier)_operation_\(index)")
                        }
                        matrix(step.rows,index:index)
                    }
                }
                .fixedSize(horizontal:true,vertical:false)
                .padding(.vertical,4)
            }
            .scrollIndicators(.visible)
            .accessibilityIdentifier(identifier)
        }
        .frame(maxWidth:.infinity,alignment:.leading)
    }

    private func matrix(_ rows: [[String]], index: Int) -> some View {
        Grid(alignment:.trailing,horizontalSpacing:12,verticalSpacing:0) {
            ForEach(rows.indices,id:\.self) { row in
                GridRow {
                    ForEach(rows[row].dropLast().indices,id:\.self) { column in
                        DefinitionMathText(text:rows[row][column])
                    }
                    DefinitionMathText(text:rows[row].last ?? "")
                        .padding(.leading,9)
                        .background(alignment:.leading) { Rectangle().frame(width:1) }
                }
            }
        }
        .fixedSize()
        .padding(.horizontal,13)
        .padding(.vertical,4)
        .overlay(alignment:.leading) { MatrixBracket(right:false).stroke(lineWidth:1.3).frame(width:8) }
        .overlay(alignment:.trailing) { MatrixBracket(right:true).stroke(lineWidth:1.3).frame(width:8) }
        .accessibilityElement(children:.ignore)
        .accessibilityLabel(rows.map { $0.joined(separator:", ") }.joined(separator:"; "))
        .accessibilityIdentifier("\(identifier)_state_\(index)")
    }
}
