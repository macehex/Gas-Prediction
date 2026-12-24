
#let cover(
  university: none,
  school: none,
  logo: none,
  report-type: none,
  course: none,
  title: none,
  instructor: none,
  group: none,
  members: (),
  city: none,
  date: none,
) = {
  set text(font: "New Computer Modern", size: 11pt)
  set par(
    first-line-indent: 0pt,
    justify: false,
    leading: 0.65em,
    spacing: 0.65em,
  )
  set align(center)

  let has-role = members.any(m => "role" in m)

  let header = ([No.], [Full Name], [Student ID])

  if has-role {
    header = header.push([Role])
  }

  let rows = members.enumerate().map(((i, m)) => {
    let row = (str(i + 1), m.name, m.id)

    if has-role {
      row = row.push(m.at("role", default: []))
    }

    row
  }).flatten()

  text(14pt, weight: "bold", university)
  v(2pt)

  if school != none {
    text(11pt, weight: "bold", school)
  }

  v(0.7cm)

  if logo != none {
    logo
  }

  v(0.9cm)

  text(25pt, weight: "bold", report-type)
  v(6pt)

  text(15pt, course)
  v(1cm)

  line(length: 100%, stroke: 0.6pt)
  v(0.5cm)

  text(18pt, weight: "bold", title)
  v(0.5cm)

  line(length: 100%, stroke: 0.6pt)
  v(0.8cm)

  if instructor != none {
    [Instructor: #instructor]
  }

  v(1.2cm)

  if group != none {
    text(13pt, weight: "bold")[Group #group Members]
  }

  v(30pt)

  align(center, table(
    columns: if has-role { 4 } else { 3 },
    table.header(..header),
    ..rows,
  ))

  v(1fr)

  (
    city,
    if date != none {
      date.display("[day] [month repr:long] [year]")
    },
  ).filter(x => x != none).join(", ")
}
