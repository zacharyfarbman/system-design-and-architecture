// =====================================================================
// Diagram helpers for the System Design & Architecture guides. Every diagram
// in the guides is drawn here, in Typst (with CeTZ). No Mermaid, no images.
//
//   #msgflow(parts, msgs)        sequence / message-flow diagram (L7 view 1)
//   #busflow(steps)              an event bus history: publisher → bus → subscribers
//   #statemachine(states, trans) a component lifecycle with failure paths (L7 view 2)
//   #components(boxes, links)    component boxes, owned data, logical vs physical lines
//   #pipeline(step)              the five-step L6 strip with the current step lit
//
// Arrow language (shared with the trainer):
//   solid Burnt Sienna  = synchronous call, the sender waits
//   dashed Turquoise    = asynchronous message or event, the sender moves on
//   Peach Red           = failure path
// See CONTRIBUTING.md ("Diagrams") for an example of every helper.
// =====================================================================

#import "@preview/cetz:0.4.2"
#import "template.typ": c-ink, c-drab-ink, c-sienna-ink, c-peach-ink, c-turq-deep, wada-drab, wada-sienna, wada-peach, wada-turquoise, c-muted

#let _dsans = ("Avenir Next", "Helvetica Neue", "Helvetica", "Libertinus Sans")
#let _dmono = ("JetBrainsMono NF", "JetBrains Mono", "Menlo", "DejaVu Sans Mono")
#let _t(body, size: 8pt, fill: c-ink, weight: "regular", font: _dsans) = text(font: font, size: size, fill: fill, weight: weight, [#body])

#let _sync = (paint: wada-sienna, thickness: 1pt)
#let _async = (paint: c-turq-deep, thickness: 1pt, dash: "dashed")
#let _fail = (paint: c-peach-ink, thickness: 1pt)
#let _stroke(kind) = if kind == "sync" { _sync } else if kind == "fail" { _fail } else if kind == "reply" { (paint: c-muted, thickness: 0.8pt, dash: "dotted") } else { _async }
#let _col(kind) = if kind == "sync" { wada-sienna } else if kind == "fail" { c-peach-ink } else if kind == "reply" { c-muted } else { c-turq-deep }
#let _sgn(v) = if v > 0 { 1 } else if v < 0 { -1 } else { 0 }
#let _mark(kind) = (end: "stealth", fill: _col(kind), scale: 0.65)

// =====================================================================
// Message flow
//   #msgflow(("App", "Ordering", "Payment"),
//     (("App", "Ordering", "PlaceOrder", "sync"),
//      ("Ordering", "Payment", "AuthoriseCard", "sync"),
//      ("Payment", "Ordering", "PaymentTaken", "async")))
//   kind: "sync" | "async" | "reply" | "fail"
// =====================================================================
#let msgflow(parts, msgs, gap: 2.6, step: 0.72, scale: 1, legend: true) = {
  let X(name) = parts.position(p => p == name) * gap
  let bottom = -(msgs.len() + 0.6) * step
  cetz.canvas(length: scale * 1cm, {
    import cetz.draw: *
    for (i, p) in parts.enumerate() {
      let x = i * gap
      rect((x - 1.0, 0.05), (x + 1.0, 0.62), fill: wada-drab.lighten(70%), stroke: 0.8pt + c-drab-ink, radius: 0.08)
      content((x, 0.335), _t(p, size: 8pt, weight: "bold"))
      line((x, 0.05), (x, bottom), stroke: (paint: c-drab-ink.lighten(30%), thickness: 0.6pt, dash: "dashed"))
    }
    for (k, m) in msgs.enumerate() {
      let (a, b, label, kind) = m
      let y = -(k + 0.75) * step
      let xa = X(a)
      let xb = X(b)
      if xa == xb {
        // a message to itself: a small loop
        line((xa, y), (xa + 0.5, y), (xa + 0.5, y - 0.28), (xa + 0.05, y - 0.28), stroke: _stroke(kind), mark: _mark(kind))
        content((xa + 0.6, y - 0.14), anchor: "west", _t(label, size: 7pt, fill: _col(kind), font: _dmono))
      } else {
        let dir = if xb > xa { 1 } else { -1 }
        line((xa + dir * 0.04, y), (xb - dir * 0.06, y), stroke: _stroke(kind), mark: _mark(kind))
        content(((xa + xb) / 2, y + 0.06), anchor: "south", _t(label, size: 7pt, fill: _col(kind), font: _dmono))
      }
    }
    if legend {
      let y = bottom - 0.35
      line((0, y), (0.7, y), stroke: _sync, mark: _mark("sync"))
      content((0.8, y), anchor: "west", _t("sync: the sender waits", size: 6.5pt, fill: c-muted))
      line((3.4, y), (4.1, y), stroke: _async, mark: _mark("async"))
      content((4.2, y), anchor: "west", _t("async: the sender moves on", size: 6.5pt, fill: c-muted))
    }
  })
}

// =====================================================================
// Event bus history (one row per event, in the order the bus delivers them)
//   #busflow((("Booking", "SEAT_HELD", ("Payment", "Analytics")),
//             ("Payment", "PAYMENT_TAKEN", ("Ticketing",)),
//             ("Ticketing", "TICKET_ISSUED", ())))    // () = published, nobody subscribes
//   A row may add a 4th element "fail" to draw it as a failure event.
// =====================================================================
#let busflow(steps, scale: 1, step: 0.72) = {
  cetz.canvas(length: scale * 1cm, {
    import cetz.draw: *
    let top = 0.55
    let bottom = -(steps.len()) * step - 0.1
    // the bus: a shaded column in the middle
    rect((2.35, bottom), (5.35, top), fill: wada-turquoise.lighten(55%), stroke: 0.6pt + c-turq-deep.lighten(35%), radius: 0.1)
    content((3.85, top - 0.2), _t("EVENT BUS (FIFO)", size: 6.5pt, weight: "bold", fill: c-turq-deep))
    content((0.9, top - 0.2), _t("PUBLISHER", size: 6.5pt, weight: "bold", fill: c-muted))
    content((7.3, top - 0.2), _t("DELIVERED TO", size: 6.5pt, weight: "bold", fill: c-muted))
    for (k, s) in steps.enumerate() {
      let (pub, ev, subs) = (s.at(0), s.at(1), s.at(2))
      let failed = s.len() > 3 and s.at(3) == "fail"
      let y = -(k + 0.35) * step
      rect((0, y - 0.22), (1.8, y + 0.22), fill: wada-drab.lighten(72%), stroke: 0.7pt + c-drab-ink, radius: 0.06)
      content((0.9, y), _t(pub, size: 7.5pt, weight: "bold"))
      let col = if failed { c-peach-ink } else { c-ink }
      line((1.82, y), (2.6, y), stroke: (paint: c-sienna-ink, thickness: 0.9pt), mark: (end: "stealth", fill: c-sienna-ink, scale: 0.55))
      let pill-stroke = if subs.len() == 0 { (paint: c-muted, thickness: 0.7pt, dash: "dashed") } else { 0.8pt + col }
      rect((2.65, y - 0.2), (5.05, y + 0.2), fill: white, stroke: pill-stroke, radius: 0.2)
      content((3.85, y), _t(ev, size: 6.8pt, weight: "bold", fill: col, font: _dmono))
      if subs.len() > 0 {
        line((5.08, y), (5.85, y), stroke: _async, mark: _mark("async"))
        content((5.95, y), anchor: "west", _t(subs.join(", "), size: 7.5pt))
      } else {
        content((5.95, y), anchor: "west", _t("(no subscribers)", size: 7pt, fill: c-muted))
      }
    }
  })
}

// =====================================================================
// State machine
//   #statemachine(
//     (("New", 0, 0), ("Paid", 2.4, 0), ("Cancelled", 2.4, -1.5)),
//     (("New", "Paid", "PaymentTaken", "ok"),
//      ("New", "Cancelled", "PaymentDeclined", "fail")),
//     initial: "New", final: ("Cancelled",))
//   kind: "ok" (happy path) | "fail" (failure path) | "back" (curves above: a return edge)
//   Spacing: put states at least 3.2 apart horizontally and 1.6 vertically so edge labels have room.
// =====================================================================
#let statemachine(states, trans, initial: none, final: (), w: 1.55, h: 0.56, scale: 1) = {
  let pos = (:)
  for s in states { pos.insert(s.at(0), (s.at(1), s.at(2))) }
  let failish = trans.filter(t => t.at(3) == "fail").map(t => t.at(1))
  // point on the border of the box centred at c, in the direction of p
  let edge(c, p) = {
    let dx = p.at(0) - c.at(0)
    let dy = p.at(1) - c.at(1)
    if dx == 0 and dy == 0 { return c }
    let sx = if dx == 0 { 1e9 } else { (w / 2) / calc.abs(dx) }
    let sy = if dy == 0 { 1e9 } else { (h / 2) / calc.abs(dy) }
    let s = calc.min(sx, sy)
    (c.at(0) + dx * s, c.at(1) + dy * s)
  }
  cetz.canvas(length: scale * 1cm, {
    import cetz.draw: *
    for (name, x, y) in states {
      let is-fail = name in failish and not trans.any(t => t.at(1) == name and t.at(3) == "ok")
      let fill = if is-fail { wada-peach.lighten(85%) } else { wada-turquoise.lighten(45%) }
      let st = if is-fail { 0.9pt + c-peach-ink } else { 0.9pt + c-turq-deep }
      rect((x - w / 2, y - h / 2), (x + w / 2, y + h / 2), fill: fill, stroke: st, radius: 0.22)
      if name in final { rect((x - w / 2 + 0.05, y - h / 2 + 0.05), (x + w / 2 - 0.05, y + h / 2 - 0.05), stroke: 0.5pt + st.paint, radius: 0.18) }
      content((x, y), _t(name, size: 7.8pt, weight: "bold"))
    }
    if initial != none {
      let (x, y) = pos.at(initial)
      circle((x - w / 2 - 0.55, y), radius: 0.09, fill: c-ink, stroke: none)
      line((x - w / 2 - 0.45, y), (x - w / 2 - 0.02, y), stroke: 0.8pt + c-ink, mark: (end: "stealth", fill: c-ink, scale: 0.55))
    }
    for t in trans {
      let (a, b, label, kind) = t
      let pa = pos.at(a)
      let pb = pos.at(b)
      let col = if kind == "fail" { c-peach-ink } else if kind == "back" { c-drab-ink } else { c-turq-deep }
      if kind == "back" {
        let lift = 0.75
        let p1 = (pa.at(0), pa.at(1) + h / 2)
        let p2 = (pb.at(0), pb.at(1) + h / 2)
        bezier(p1, p2, (pa.at(0), pa.at(1) + h / 2 + lift), (pb.at(0), pb.at(1) + h / 2 + lift), stroke: (paint: col, thickness: 0.8pt, dash: "dashed"), mark: (end: "stealth", fill: col, scale: 0.55))
        content(((pa.at(0) + pb.at(0)) / 2, calc.max(pa.at(1), pb.at(1)) + h / 2 + lift * 0.78), anchor: "south", _t(label, size: 6.6pt, fill: col, font: _dmono))
      } else {
        let s = edge(pa, pb)
        let e = edge(pb, pa)
        line(s, e, stroke: (paint: col, thickness: 0.9pt), mark: (end: "stealth", fill: col, scale: 0.6))
        let mx = (s.at(0) + e.at(0)) / 2
        let my = (s.at(1) + e.at(1)) / 2
        let vertical = calc.abs(s.at(0) - e.at(0)) < 0.3
        if vertical { content((mx + 0.08, my), anchor: "west", _t(label, size: 6.6pt, fill: col, font: _dmono)) }
        else { content((mx, my + 0.07), anchor: "south", _t(label, size: 6.6pt, fill: col, font: _dmono)) }
      }
    }
  })
}

// =====================================================================
// Components
//   #components(
//     (("Menu", "menus, prices", 0, 0, false), ("Order", "orders, status", 3.2, 0, true)),
//     (("Order", "Menu", "getPrice()", "sync"),))
//   box: (name, owns, x, y, physical)  physical = true draws a solid border (own process + database),
//                                       false a dashed one (a logical module inside one deployable)
//   Spacing: centres at least 4.2 apart horizontally (2.2 vertically) leave room for link labels.
// =====================================================================
#let components(boxes, links, w: 2.5, h: 1.05, scale: 1) = {
  let pos = (:)
  for b in boxes { pos.insert(b.at(0), (b.at(2), b.at(3))) }
  let label-w = (w - 0.2) * 1cm * scale
  cetz.canvas(length: scale * 1cm, {
    import cetz.draw: *
    for (name, owns, x, y, physical) in boxes {
      let st = if physical { 1.3pt + c-ink } else { (paint: c-drab-ink, thickness: 1pt, dash: "dashed") }
      rect((x - w / 2, y - h / 2), (x + w / 2, y + h / 2), fill: wada-drab.lighten(82%), stroke: st, radius: 0.1)
      content((x, y + 0.2), _t(name, size: 8.2pt, weight: "bold"))
      content((x, y - 0.2), box(width: label-w, { set par(justify: false); set text(hyphenate: false); align(center, _t("owns: " + owns, size: 6.6pt, fill: c-muted)) }))
    }
    for (a, b, label, kind) in links {
      let pa = pos.at(a)
      let pb = pos.at(b)
      let dx = pb.at(0) - pa.at(0)
      let dy = pb.at(1) - pa.at(1)
      let horiz = calc.abs(dx) >= calc.abs(dy)
      let s = if horiz { (pa.at(0) + w / 2 * _sgn(dx), pa.at(1)) } else { (pa.at(0), pa.at(1) + h / 2 * _sgn(dy)) }
      let e = if horiz { (pb.at(0) - w / 2 * _sgn(dx), pb.at(1)) } else { (pb.at(0), pb.at(1) - h / 2 * _sgn(dy)) }
      line(s, e, stroke: _stroke(kind), mark: _mark(kind))
      let mx = (s.at(0) + e.at(0)) / 2
      let my = (s.at(1) + e.at(1)) / 2
      if horiz { content((mx, my + 0.07), anchor: "south", _t(label, size: 6.6pt, fill: _col(kind), font: _dmono)) }
      else { content((mx + 0.08, my), anchor: "west", _t(label, size: 6.6pt, fill: _col(kind), font: _dmono)) }
    }
  })
}

// =====================================================================
// The L6 pipeline strip:  #pipeline(3)  lights step 3 (Decompose)
// =====================================================================
#let pipeline(step, scale: 1) = {
  let names = ("Gather", "Translate", "Decompose", "Decide", "Iterate")
  cetz.canvas(length: scale * 1cm, {
    import cetz.draw: *
    for (i, n) in names.enumerate() {
      let x = i * 2.95
      let lit = i + 1 == step
      rect((x, 0), (x + 2.5, 0.62), fill: if lit { wada-sienna } else { wada-drab.lighten(75%) }, stroke: 0.7pt + if lit { wada-sienna } else { c-drab-ink.lighten(30%) }, radius: 0.1)
      content((x + 1.25, 0.31), _t(str(i + 1) + "  " + n, size: 8pt, weight: "bold", fill: if lit { white } else { c-ink }))
      if i < 4 { line((x + 2.55, 0.31), (x + 2.9, 0.31), stroke: 0.8pt + c-drab-ink, mark: (end: "stealth", fill: c-drab-ink, scale: 0.5)) }
    }
  })
}
