// Full LaTeX-Style (New Computer Modern) HUST Course Project Template
// - Full report in authentic LaTeX Computer Modern typography ("New Computer Modern" + "New Computer Modern Math")
// - Exact classic HUST SoICT cover page (Page 1)
// - Generous 11.5pt body font, proper academic spacing, mandatory pagebreak per chapter
// - Refined navy/teal accents, clean booktabs-style tinted tables, KPI cards, and algorithm boxes

#let in-appendix = state("in-appendix", false)
#let body-started = state("body-started", false)

#let navy = rgb("#1B365D")
#let teal = rgb("#007373")
#let coral = rgb("#D95F02")
#let ink = rgb("#111827")
#let slate = rgb("#475569")
#let borderc = rgb("#CBD5E1")
#let softbg = rgb("#F4F7FA")
#let headerbg = rgb("#E8EFF7")

// KPI highlight card
#let kpi-box(val, lbl) = box(
  width: 100%,
  inset: (x: 6pt, y: 8pt),
  radius: 4pt,
  fill: softbg,
  stroke: (top: 2.2pt + navy, rest: 0.5pt + borderc),
)[
  #align(center)[
    #text(font: "New Computer Modern", size: 12.5pt, weight: "bold", fill: navy)[#val] \
    #v(2pt)
    #text(font: "New Computer Modern", size: 8.8pt, fill: slate)[#lbl]
  ]
]

// Exact HUST Cover Page matching the user's SoICT IT4930 layout (LaTeX New Computer Modern)
#let hust-cover(
  university: "ĐẠI HỌC BÁCH KHOA HÀ NỘI",
  school: "TRƯỜNG CÔNG NGHỆ THÔNG TIN VÀ TRUYỀN THÔNG",
  report-type: "ĐỒ ÁN MÔN HỌC",
  course: "Nhập môn Khoa học dữ liệu (IT4930)",
  title-lines: (),
  advisor-label: "Giảng viên hướng dẫn:",
  advisor: "TS. Đàm Quang Tuấn",
  group-label: "Nhóm:",
  group: "12",
  students-label: "Sinh viên thực hiện:",
  students: (),
  location-date: "HÀ NỘI, 12/2026",
) = {
  set page(
    paper: "a4",
    margin: (left: 2.0cm, right: 2.0cm, top: 2.5cm, bottom: 2.3cm),
    header: none,
    footer: none,
    numbering: none,
  )
  set text(font: "New Computer Modern", size: 12pt, fill: black)

  align(center)[
    #text(size: 13pt, weight: "bold")[#university] \
    #v(0.25cm)
    #text(size: 12.6pt, weight: "bold")[#school]
  ]

  v(2.6cm)

  align(center)[
    #text(size: 24pt, weight: "bold")[#report-type] \
    #v(0.45cm)
    #text(size: 14pt, weight: "regular")[#course]
  ]

  v(1.65cm)

  align(center)[
    #par(leading: 0.95em)[
      #for (idx, line) in title-lines.enumerate() {
        text(size: 15.5pt, weight: "bold")[#line]
        if idx < title-lines.len() - 1 { linebreak() }
      }
    ]
  ]

  v(2.1cm)

  align(center)[
    #grid(
      columns: (auto, auto),
      column-gutter: 1.4em,
      row-gutter: 0.9em,
      align: (left, left),
      [*#advisor-label*], [#advisor],
      [*#group-label*], [#group],
      [*#students-label*], [#students.at(0)],
      ..for s in students.slice(1) {
        ([], [#s])
      }
    )
  ]

  v(1fr)

  align(center)[
    #text(size: 11.5pt, weight: "bold")[#location-date]
  ]

  pagebreak()
  counter(page).update(1)
}

// Front-matter chapter-style heading (always starts on new page)
#let front-heading(title, break-before: true) = {
  if break-before { pagebreak(weak: true) }
  block(above: 0.2cm, below: 0.6cm, sticky: true)[
    #text(font: "New Computer Modern", size: 15pt, weight: "bold", fill: navy)[#title]
    #v(-4pt)
    #line(length: 100%, stroke: 0.9pt + navy)
  ]
}

// Clean LaTeX booktabs-style table with subtle modern navy tint
#let acad-table(columns: auto, align: auto, ..args) = {
  set text(font: "New Computer Modern", size: 9.5pt, fill: ink)
  set par(leading: 0.65em, justify: false)
  show raw: set text(font: "DejaVu Sans Mono", size: 7.5pt)
  table(
    columns: columns,
    align: align,
    inset: (x: 5.5pt, y: 5.0pt),
    stroke: (x, y) => (
      top: if y == 0 { 1.15pt + navy } else if y == 1 { 0.75pt + navy } else { 0.35pt + borderc },
      bottom: 0.85pt + navy,
      left: none,
      right: none,
    ),
    fill: (_, y) => if y == 0 { headerbg } else if calc.odd(y) { none } else { rgb("#F8FAFC") },
    ..args,
  )
}

// Compact multi-column table (readable 8.6pt LaTeX serif)
#let compact-table(columns: auto, align: auto, ..args) = {
  set text(font: "New Computer Modern", size: 8.6pt, fill: ink)
  set par(leading: 0.58em, justify: false)
  show raw: set text(font: "DejaVu Sans Mono", size: 7.0pt)
  table(
    columns: columns,
    align: align,
    inset: (x: 4.2pt, y: 4.0pt),
    stroke: (x, y) => (
      top: if y == 0 { 1.15pt + navy } else if y == 1 { 0.75pt + navy } else { 0.3pt + borderc },
      bottom: 0.8pt + navy,
      left: none,
      right: none,
    ),
    fill: (_, y) => if y == 0 { headerbg } else if calc.odd(y) { none } else { rgb("#F8FAFC") },
    ..args,
  )
}

// LaTeX algorithm card with clean subtle navy/teal styling
#let algo-box(label-prefix: "Thuật toán", number: 1, title: "", body) = {
  block(
    width: 100%,
    breakable: false,
    above: 12pt,
    below: 14pt,
    radius: 3pt,
    fill: softbg,
    stroke: (left: 2.5pt + teal, top: 0.6pt + borderc, right: 0.6pt + borderc, bottom: 0.6pt + borderc),
    inset: (x: 10pt, y: 8pt),
  )[
    #text(font: "New Computer Modern", size: 10.5pt, weight: "bold", fill: navy)[#label-prefix #number: #title]
    #v(2pt)
    #line(length: 100%, stroke: 0.5pt + borderc)
    #v(4pt)
    #set text(font: "New Computer Modern", size: 10.0pt, fill: ink)
    #set par(leading: 0.72em, justify: false)
    #body
  ]
}

// Finding / insight callout box
#let finding-box(title, body) = {
  block(
    width: 100%,
    breakable: false,
    above: 10pt,
    below: 12pt,
    radius: 3pt,
    fill: softbg,
    stroke: (left: 2.5pt + navy, rest: 0.5pt + borderc),
    inset: (x: 10pt, y: 8pt),
  )[
    #text(font: "New Computer Modern", size: 10.5pt, weight: "bold", fill: navy)[#title] \
    #v(2pt)
    #set text(font: "New Computer Modern", size: 10.2pt, fill: ink)
    #body
  ]
}

// Main document wrapper: Full LaTeX New Computer Modern, 11.5pt, proper spacing, chapter pagebreaks
#let hust-report(
  lang: "vi",
  chapter-word: "Chương",
  appendix-word: "Phụ lục",
  fig-supplement: "Hình",
  tbl-supplement: "Bảng",
  eq-supplement: "Công thức",
  doc,
) = {
  set document(title: if lang == "vi" { "Đồ án môn học IT4930 — Nhóm 12" } else { "IT4930 Course Project Report — Group 12" })
  set text(lang: lang, font: "New Computer Modern", size: 11.5pt, fill: ink)
  set par(justify: true, leading: 0.78em, spacing: 1.05em, first-line-indent: 0pt)
  set list(spacing: 0.65em, indent: 0.8em)
  set enum(spacing: 0.65em, indent: 0.8em)

  // Clean inline code matching LaTeX \texttt with soft pill highlight
  show raw.where(block: false): box.with(
    fill: rgb("#F1F5F9"),
    inset: (x: 2.5pt, y: 0pt),
    outset: (y: 1.8pt),
    radius: 2pt,
  )
  show raw: set text(font: "DejaVu Sans Mono", size: 9.0pt, fill: rgb("#0F172A"))

  // Proper spacing around block equations and figures
  show math.equation.where(block: true): set block(above: 11pt, below: 11pt)
  show figure: set block(above: 13pt, below: 14pt)

  set page(
    paper: "a4",
    margin: (left: 2.5cm, right: 2.0cm, top: 2.4cm, bottom: 2.3cm),
    numbering: "i",
    number-align: center,
    header: context {
      if not body-started.get() { return }
      let cur-page = here().page()
      let headings-on-page = query(heading.where(level: 1)).filter(h => h.location().page() == cur-page)
      if headings-on-page.len() > 0 { return }
      let prev-h = query(selector(heading.where(level: 1)).before(here()))
      if prev-h.len() == 0 { return }
      let h = prev-h.last()
      let num-str = if h.numbering != none {
        let nums = counter(heading).at(h.location())
        if in-appendix.at(h.location()) {
          appendix-word + " " + numbering("A", ..nums) + ". "
        } else {
          chapter-word + " " + numbering("1", ..nums) + ". "
        }
      } else { "" }
      set text(font: "New Computer Modern", size: 9.2pt, style: "italic", fill: slate)
      align(right)[#num-str#h.body]
      v(-6pt)
      line(length: 100%, stroke: 0.45pt + borderc)
    },
    footer: context {
      set text(font: "New Computer Modern", size: 10.0pt, fill: slate)
      align(center)[#counter(page).display()]
    },
  )

  // Chapter-scoped figure and equation numbering (e.g. 1.1, 3.2, A.1)
  set figure(numbering: n => context {
    let ch = counter(heading).get().first()
    if in-appendix.get() {
      numbering("A", ch) + "." + str(n)
    } else if ch > 0 {
      str(ch) + "." + str(n)
    } else {
      str(n)
    }
  })

  show figure.where(kind: image): set figure(supplement: fig-supplement)
  show figure.where(kind: table): set figure(supplement: tbl-supplement)
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.where(kind: table): set block(breakable: false)

  show figure.caption: it => context {
    set text(font: "New Computer Modern", size: 9.8pt, fill: slate)
    set par(justify: false, leading: 0.62em)
    let prefix = text(fill: navy, weight: "bold")[#it.supplement #it.counter.display(it.numbering):]
    align(center)[#prefix #it.body]
  }

  set math.equation(
    supplement: eq-supplement,
    numbering: n => context {
      let ch = counter(heading).get().first()
      if in-appendix.get() {
        "(" + numbering("A", ch) + "." + str(n) + ")"
      } else if ch > 0 {
        "(" + str(ch) + "." + str(n) + ")"
      } else {
        "(" + str(n) + ")"
      }
    },
  )

  // Heading hierarchy: mandatory pagebreak at EVERY Chapter (level 1), proper academic spacing
  set heading(numbering: "1.1")

  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    counter(figure.where(kind: image)).update(0)
    counter(figure.where(kind: table)).update(0)
    counter(math.equation).update(0)
    block(above: 0.2cm, below: 0.75cm, sticky: true)[
      #set text(font: "New Computer Modern", size: 15.5pt, weight: "bold", fill: navy)
      #set par(justify: false, leading: 0.72em)
      #context {
        if it.numbering != none {
          let nums = counter(heading).get()
          let pref = if in-appendix.get() {
            appendix-word + " " + numbering("A", ..nums) + ". "
          } else {
            chapter-word + " " + numbering("1", ..nums) + ". "
          }
          align(left)[#pref#it.body]
        } else {
          align(left)[#it.body]
        }
      }
      #v(-4pt)
      #line(length: 100%, stroke: 0.95pt + navy)
    ]
  }

  show heading.where(level: 2): it => {
    block(above: 16pt, below: 7pt, sticky: true)[
      #set text(font: "New Computer Modern", size: 12.8pt, weight: "bold", fill: navy)
      #set par(justify: false)
      #if it.numbering != none { counter(heading).display() + h(0.55em) }
      #it.body
    ]
  }

  show heading.where(level: 3): it => {
    block(above: 12pt, below: 5pt, sticky: true)[
      #set text(font: "New Computer Modern", size: 11.5pt, weight: "bold", style: "italic", fill: teal)
      #set par(justify: false)
      #if it.numbering != none { counter(heading).display() + h(0.55em) }
      #it.body
    ]
  }

  // Outline styling: LaTeX New Computer Modern with navy chapters and exact chapter-scoped Fig/Table numbers
  show outline.entry: it => {
    let el = it.element
    let loc = el.location()
    if el.func() == figure {
      let ch = counter(heading).at(loc).first()
      let num = counter(figure.where(kind: el.kind)).at(loc).first()
      let is-app = in-appendix.at(loc)
      let num-str = if is-app { numbering("A", ch) + "." + str(num) } else if ch > 0 { str(ch) + "." + str(num) } else { str(num) }
      let cap = if el.caption != none { el.caption.body } else { [] }
      link(loc, it.indented(text(fill: navy, weight: "bold")[#el.supplement #num-str.], [#cap #h(4pt) #box(width: 1fr, repeat([.])) #h(4pt) #it.page()]))
    } else if el.func() == heading and el.level == 1 {
      v(5pt, weak: true)
      if el.numbering != none {
        let nums = counter(heading).at(loc)
        let is-app = in-appendix.at(loc)
        let pref = if is-app {
          appendix-word + " " + numbering("A", ..nums) + "."
        } else {
          chapter-word + " " + numbering("1", ..nums) + "."
        }
        text(font: "New Computer Modern", size: 10.8pt, weight: "bold", fill: navy)[
          #link(loc, it.indented([#pref], [#el.body #h(4pt) #box(width: 1fr, repeat([.])) #h(4pt) #it.page()]))
        ]
      } else {
        text(font: "New Computer Modern", size: 10.8pt, weight: "bold", fill: navy)[#it]
      }
    } else {
      it
    }
  }

  // Cross-chapter reference resolver: always resolve chapter/appendix number at TARGET location
  show ref: it => {
    let el = it.element
    if el != none and (el.func() == figure or el.func() == math.equation) {
      let loc = el.location()
      let ch = counter(heading).at(loc).first()
      let is-app = in-appendix.at(loc)
      let ch-str = if is-app { numbering("A", ch) } else { str(ch) }
      if el.func() == math.equation {
        let num = counter(math.equation).at(loc).first()
        link(loc, [#eq-supplement (#ch-str.#num)])
      } else {
        let num = counter(figure.where(kind: el.kind)).at(loc).first()
        link(loc, [#el.supplement #ch-str.#num])
      }
    } else {
      it
    }
  }

  // Clean LaTeX bibliography sizing so all 20 IEEE references fit cleanly
  show bibliography: set text(font: "New Computer Modern", size: 10.0pt, fill: ink)
  show bibliography: set par(leading: 0.62em, spacing: 0.65em)

  doc
}
