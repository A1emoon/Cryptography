import SwiftUI

struct WatchValueField: View {
    let title: String
    let key: String
    @Binding var value: String
    @State private var edit = false
    var body: some View {
        Button { edit = true } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.caption2).foregroundStyle(.secondary)
                Text(value.isEmpty ? "Ввести" : value).font(.system(.body, design: .monospaced))
                    .lineLimit(3).frame(maxWidth: .infinity, alignment: .leading)
            }
        }.accessibilityIdentifier("input_"+key).accessibilityValue(value.isEmpty ? "Пусто" : value)
            .sheet(isPresented: $edit) { WatchKeypad(title: title, value: $value) }
    }
}
private struct WatchKeypad: View {
    let title: String
    @Binding var value: String
    @State private var draft = ""
    @Environment(\.dismiss) private var dismiss
    private let keys = ["7","8","9","4","5","6","1","2","3","-","0",","]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 8) {
                    TextField(title, text: $draft).font(.system(.body, design: .monospaced)).accessibilityIdentifier("watchNumberDraft")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3), spacing: 5) {
                        ForEach(keys, id: \.self) { key in Button(key) { draft += key }.accessibilityIdentifier("watchKey_"+key) }
                    }
                    HStack { Button("Очистить") { draft = "" }; Button { if !draft.isEmpty { draft.removeLast() } } label: { Image(systemName: "delete.left") } }
                    CourseDisclosureGroup("Другие символы") {
                        HStack { ForEach(["^","*"," "], id: \.self) { key in Button(key == " " ? "␣" : key) { draft += key } } }
                    }
                }.padding(.horizontal, 4)
            }.navigationTitle(title)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Готово") { value = draft; dismiss() }.accessibilityIdentifier("watchNumberDone") }
                }
        }.onAppear { draft = value }
    }
}
struct CourseInputView: View {
    @ObservedObject var model: CourseTaskModel
    @State private var i = CourseInputs()
    @State private var showTonelliExamples = false
    @Environment(\.dismiss) private var dismiss
    private var kind: CourseTask { model.kind }
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            Form {
                Section {
                    if kind == .dixon {
                        Text(DixonExample.conditionDescription).font(.caption2).foregroundStyle(.secondary)
                            .fixedSize(horizontal:false,vertical:true)
                    } else {
                        Text(kind.formula).font(.system(.caption, design: .serif)).fixedSize(horizontal:false,vertical:true)
                    }
                    if kind == .inverse {
                        Picker("Объект", selection: $i.polynomials) { Text("Числа").tag(false); Text("Многочлены").tag(true) }.accessibilityIdentifier("inverseDomain")
                    }
                    if kind == .tonelli {
                        Picker("Степень", selection: $i.degree) { Text("x²").tag(2); Text("x³").tag(3) }.accessibilityIdentifier("rootDegree")
                    }
                }
                fields
                Section {
                    Button("Пример из конспекта") { let domain = i.polynomials; i = kind.initial; i.polynomials = domain }
                    if kind == .dixon {
                        CourseDisclosureGroup("Примеры с пары") {
                            ForEach(DixonExample.all) { example in
                                Button(example.title) { i = example.inputs }
                                    .accessibilityIdentifier("dixonExample_" + example.id)
                            }
                        }
                    } else if kind == .adleman {
                        Button("13ˣ ≡ 7 (mod 73)") { i=CourseInputs(); i.a="13"; i.b="7"; i.p="73" }
                    }
                    if kind == .tonelli {
                        CourseDisclosureGroup(isExpanded: $showTonelliExamples) {
                            ForEach(TonelliLectureExample.all) { example in
                                Button(example.title) { i = example.inputs; showTonelliExamples = false }.accessibilityIdentifier("tonelliExample_"+example.id)
                            }
                        } label: { Text("Примеры с пары") }
                        .id("tonelliExampleSection")
                    }
                    if !CourseTask.exam.contains(kind) {
                    CourseDisclosureGroup("Параметры") {
                        if kind == .inverse && i.polynomials {
                            Picker("Метод", selection: $i.polyMethod) { ForEach(PolynomialInverseMethod.allCases, id: \.self) { Text($0.title).tag($0) } }
                        } else if kind == .inverse || kind == .modularDivision {
                            Picker("Метод", selection: $i.method) { ForEach(ModularMethod.allCases.filter { kind == .modularDivision || $0 != .direct }) { Text($0.title).tag($0) } }
                        } else if kind == .order {
                            WatchValueField(title: "Разложение · необязательно", key: "factors", value: $i.factors)
                        }
                    }
                    }
                    Button("Решить") { model.solve(i); dismiss() }.buttonStyle(.borderedProminent).accessibilityIdentifier("courseSolve")
                }
            }.onChange(of: showTonelliExamples) { _, _ in
                Task { @MainActor in
                    await Task.yield()
                    proxy.scrollTo("tonelliExampleSection", anchor: .top)
                }
            }
            }.navigationTitle("Условие")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.accessibilityIdentifier("closeCourseInput") } }
        }.onAppear { i = model.editableInputs }
    }
    @ViewBuilder private var fields: some View {
        if kind == .dixon {
            WatchValueField(title: "m · Факторизуемое число",key:"m",value:$i.m)
            WatchValueField(title:"F · База (необязательно)",key:"dixonPrimes",value:$i.dixonPrimes)
            WatchValueField(title:"aᵢ · Список (необязательно)",key:"u",value:$i.u)
            WatchValueField(title:"Вектор (необязательно)",key:"dixonParity",value:$i.dixonParity)
        } else if kind == .adleman {
            WatchValueField(title: "a · Первообразный корень",key:"a",value:$i.a)
            WatchValueField(title: "b · Правая часть",key:"b",value:$i.b)
            WatchValueField(title: "q · Простой модуль",key:"p",value:$i.p)
            WatchValueField(title: "B · Граница базы (необязательно)",key:"factors",value:$i.factors)
        } else if kind == .triplePoint {
            WatchValueField(title: "a · Коэффициент при x",key:"a",value:$i.a)
            WatchValueField(title: "b · Свободный член",key:"b",value:$i.b)
            WatchValueField(title: "x · Координата точки A",key:"x",value:$i.x)
            WatchValueField(title: "y · Координата точки A",key:"y",value:$i.y)
            WatchValueField(title: "p · Простой модуль",key:"p",value:$i.p)
        } else if kind == .eulerJacobi {
            WatchValueField(title: "a · Основание (2 ≤ a ≤ m − 2)",key:"a",value:$i.a)
            WatchValueField(title: "m · Нечётное число больше 3",key:"m",value:$i.m)
        } else if kind == .inverse && i.polynomials {
            WatchValueField(title: "A(α) · коэффициенты", key: "polyA", value: $i.polyA)
            WatchValueField(title: "M(α) · модуль", key: "polyM", value: $i.polyM)
            WatchValueField(title: "p · простой модуль", key: "p", value: $i.p)
        } else {
            if kind == .modularDivision { WatchValueField(title: "u · числитель", key: "u", value: $i.u) }
            WatchValueField(title: kind == .polynomial ? "A(α) · коэффициенты" : kind == .modularDivision ? "v · знаменатель" : kind == .division ? "a · делимое" : "a", key: "a", value: $i.a)
            if [.doubling, .division, .polynomial].contains(kind) { WatchValueField(title: kind == .polynomial ? "B(α) · коэффициенты" : kind == .division ? "b · делитель" : "b", key: "b", value: $i.b) }
            if kind != .division && kind != .tonelli { WatchValueField(title: kind == .polynomial ? "M(α) · модуль" : "m · модуль", key: "m", value: $i.m) }
            if kind == .tonelli || kind == .polynomial { WatchValueField(title: "p · простой модуль", key: "p", value: $i.p) }
        }
    }
}
struct CipollaInputView: View {
    @ObservedObject var model: CipollaModel
    @State private var a = ""
    @State private var p = ""
    @State private var delta = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Text("x² ≡ a (mod p)").font(.system(.body, design: .serif))
                WatchValueField(title: "a · подкоренное число", key: "a", value: $a)
                WatchValueField(title: "p · простой модуль", key: "p", value: $p)
                CourseDisclosureGroup("Параметры") { WatchValueField(title: "δ · автоматически", key: "delta", value: $delta) }
                Button("Пример из конспекта") { a = "29"; p = "109"; delta = "" }
                Button("Решить") { model.a = a; model.p = p; model.delta = delta; model.hasSubmittedCondition = true; model.solve(); dismiss() }
                    .buttonStyle(.borderedProminent).accessibilityIdentifier("cipollaSolve")
            }.navigationTitle("Условие").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } } }
        }.onAppear { if model.hasSubmittedCondition { a = model.a; p = model.p; delta = model.delta } }
    }
}
struct RabinInputView: View {
    @ObservedObject var model: RabinModel
    @State private var f = ""
    @State private var q = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Text("f(x) ≡ 0 (mod q)").font(.system(.body, design: .serif))
                WatchValueField(title: "f · коэффициенты", key: "f", value: $f)
                WatchValueField(title: "q · простой модуль", key: "q", value: $q)
                Button("Пример из конспекта") { f = "1,3,2,1"; q = "7" }
                Button("Решить") { model.solve(coefficients: f, q: q); dismiss() }.buttonStyle(.borderedProminent).accessibilityIdentifier("rabinSolve")
            }.navigationTitle("Условие").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } } }
        }.onAppear { if model.hasSubmittedCondition { f = model.coefficients; q = model.q } }
    }
}
