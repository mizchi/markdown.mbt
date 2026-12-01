///| AST to JSON serialization for JS interop (mdast compatible)

///| See: https://github.com/syntax-tree/mdast

///|
/// Convert Document to JSON string (mdast format)
pub fn document_to_json(doc : @markdown.Document) -> String {
  let json = document_to_json_value(doc)
  json.stringify()
}

///|
/// Convert Document to mdast Root
fn document_to_json_value(doc : @markdown.Document) -> Json {
  let children : Array[Json] = []
  for block in doc.children {
    match block_to_json(block) {
      Some(json) => children.push(json)
      None => ()
    }
  }
  {
    "type": "root",
    "children": Json::array(children),
    "position": position_to_json(doc.span),
  }
}

///|
/// Convert Span to mdast Position
fn position_to_json(span : @markdown.Span) -> Json {
  {
    "start": { "offset": ToJson::to_json(span.from) },
    "end": { "offset": ToJson::to_json(span.to) },
  }
}

///|
fn reference_style_to_json(style : @markdown.ReferenceStyle) -> Json {
  match style {
    Full => ToJson::to_json("full")
    Collapsed => ToJson::to_json("collapsed")
    Shortcut => ToJson::to_json("shortcut")
  }
}

///|
/// Convert Block to mdast JSON (returns None for skipped nodes like BlankLines)
fn block_to_json(block : @markdown.Block) -> Json? {
  match block {
    @markdown.Block::Paragraph(children~, span~, ..) => {
      let inlines : Array[Json] = []
      for inline in children {
        match inline_to_json(inline) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "paragraph",
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::Heading(level~, children~, span~, ..) => {
      let inlines : Array[Json] = []
      for inline in children {
        match inline_to_json(inline) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "heading",
        "depth": ToJson::to_json(level),
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::FencedCode(info~, code~, span~, ..) => {
      // Parse info string: first word is lang, rest is meta
      let (lang, meta) = parse_code_info(info)
      Some({
        "type": "code",
        "lang": lang,
        "meta": meta,
        "value": ToJson::to_json(code),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::MathBlock(value~, span~, ..) =>
      Some({
        "type": "math",
        "value": ToJson::to_json(value),
        "position": position_to_json(span),
      })
    @markdown.Block::Directive(name~, meta~, children~, span~, ..) => {
      let blocks : Array[Json] = []
      for child in children {
        match block_to_json(child) {
          Some(json) => blocks.push(json)
          None => ()
        }
      }
      Some({
        "type": "containerDirective",
        "name": ToJson::to_json(name),
        "meta": ToJson::to_json(meta),
        "children": Json::array(blocks),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::DefinitionList(items~, span~, ..) => {
      let json_items : Array[Json] = []
      for item in items {
        let term : Array[Json] = []
        for inline in item.term {
          match inline_to_json(inline) {
            Some(json) => term.push(json)
            None => ()
          }
        }
        let definitions : Array[Json] = []
        for definition in item.definitions {
          let inlines : Array[Json] = []
          for inline in definition {
            match inline_to_json(inline) {
              Some(json) => inlines.push(json)
              None => ()
            }
          }
          definitions.push(Json::array(inlines))
        }
        json_items.push({
          "term": Json::array(term),
          "definitions": Json::array(definitions),
        })
      }
      Some({
        "type": "definitionList",
        "items": Json::array(json_items),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::Attributed(block~, attributes~, span~) => {
      let attrs : Array[Json] = []
      for attribute in attributes {
        attrs.push({
          "name": ToJson::to_json(attribute.name),
          "value": ToJson::to_json(attribute.value),
        })
      }
      Some({
        "type": "attributed",
        "attributes": Json::array(attrs),
        "child": match block_to_json(block) {
          Some(json) => json
          None => Json::null()
        },
        "position": position_to_json(span),
      })
    }
    @markdown.Block::IndentedCode(code~, span~, ..) =>
      Some({
        "type": "code",
        "lang": Json::null(),
        "meta": Json::null(),
        "value": ToJson::to_json(code),
        "position": position_to_json(span),
      })
    @markdown.Block::Blockquote(children~, span~, ..) => {
      let blocks : Array[Json] = []
      for child in children {
        match block_to_json(child) {
          Some(json) => blocks.push(json)
          None => ()
        }
      }
      Some({
        "type": "blockquote",
        "children": Json::array(blocks),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::Alert(kind~, children~, span~, ..) => {
      let blocks : Array[Json] = []
      for child in children {
        match block_to_json(child) {
          Some(json) => blocks.push(json)
          None => ()
        }
      }
      Some({
        "type": "alert",
        "kind": alert_kind_to_json(kind),
        "children": Json::array(blocks),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::BulletList(items~, tight~, span~, ..) => {
      let list_items : Array[Json] = []
      for item in items {
        list_items.push(list_item_to_json(item, tight))
      }
      Some({
        "type": "list",
        "ordered": ToJson::to_json(false),
        "spread": ToJson::to_json(!tight),
        "children": Json::array(list_items),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::OrderedList(start~, items~, tight~, span~, ..) => {
      let list_items : Array[Json] = []
      for item in items {
        list_items.push(list_item_to_json(item, tight))
      }
      Some({
        "type": "list",
        "ordered": ToJson::to_json(true),
        "start": ToJson::to_json(start),
        "spread": ToJson::to_json(!tight),
        "children": Json::array(list_items),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::ThematicBreak(span~, ..) =>
      Some({ "type": "thematicBreak", "position": position_to_json(span) })
    @markdown.Block::HtmlBlock(html~, span~, ..) =>
      Some({
        "type": "html",
        "value": ToJson::to_json(html),
        "position": position_to_json(span),
      })
    @markdown.Block::Table(header~, alignments~, rows~, span~, ..) => {
      let table_rows : Array[Json] = []
      // Header row
      let header_cells : Array[Json] = []
      for cell in header {
        header_cells.push(table_cell_to_json(cell))
      }
      table_rows.push({
        "type": "tableRow",
        "children": Json::array(header_cells),
      })
      // Data rows
      for row in rows {
        let cells : Array[Json] = []
        for cell in row {
          cells.push(table_cell_to_json(cell))
        }
        table_rows.push({ "type": "tableRow", "children": Json::array(cells) })
      }
      // Alignments
      let align_array : Array[Json] = []
      for align in alignments {
        align_array.push(table_align_to_json(align))
      }
      Some({
        "type": "table",
        "align": Json::array(align_array),
        "children": Json::array(table_rows),
        "position": position_to_json(span),
      })
    }
    @markdown.Block::BlankLines(..) =>
      // mdast doesn't have blank lines node
      None
    @markdown.Block::FootnoteDefinition(label~, children~, span~, ..) => {
      let blocks : Array[Json] = []
      for child in children {
        match block_to_json(child) {
          Some(json) => blocks.push(json)
          None => ()
        }
      }
      Some({
        "type": "footnoteDefinition",
        "identifier": ToJson::to_json(label),
        "label": ToJson::to_json(label),
        "children": Json::array(blocks),
        "position": position_to_json(span),
      })
    }
  }
}

///|
fn alert_kind_to_json(kind : @markdown.AlertKind) -> Json {
  match kind {
    Note => ToJson::to_json("note")
    Tip => ToJson::to_json("tip")
    Important => ToJson::to_json("important")
    Warning => ToJson::to_json("warning")
    Caution => ToJson::to_json("caution")
  }
}

///|
/// Parse code info string into lang and meta
fn parse_code_info(info : String) -> (Json, Json) {
  if info.is_empty() {
    return (Json::null(), Json::null())
  }
  match info[:].find(" "[:]) {
    None => (ToJson::to_json(info), Json::null())
    Some(space) => {
      let lang = info[:space].to_owned()
      let meta = info[space + 1:].to_owned()
      (
        ToJson::to_json(lang),
        if meta.is_empty() {
          Json::null()
        } else {
          ToJson::to_json(meta)
        },
      )
    }
  }
}

///|
/// Convert ListItem to mdast JSON
fn list_item_to_json(item : @markdown.ListItem, tight : Bool) -> Json {
  let blocks : Array[Json] = []
  for child in item.children {
    match block_to_json(child) {
      Some(json) => blocks.push(json)
      None => ()
    }
  }
  let checked : Json = match item.checked {
    Some(v) => ToJson::to_json(v)
    None => Json::null()
  }
  {
    "type": "listItem",
    "spread": ToJson::to_json(!tight),
    "checked": checked,
    "children": Json::array(blocks),
    "position": position_to_json(item.span),
  }
}

///|
/// Convert TableCell to mdast JSON
fn table_cell_to_json(cell : @markdown.TableCell) -> Json {
  let inlines : Array[Json] = []
  for inline in cell.children {
    match inline_to_json(inline) {
      Some(json) => inlines.push(json)
      None => ()
    }
  }
  {
    "type": "tableCell",
    "children": Json::array(inlines),
    "position": position_to_json(cell.span),
  }
}

///|
/// Convert TableAlign to mdast AlignType
fn table_align_to_json(align : @markdown.TableAlign) -> Json {
  match align {
    @markdown.TableAlign::Left => ToJson::to_json("left")
    @markdown.TableAlign::Center => ToJson::to_json("center")
    @markdown.TableAlign::Right => ToJson::to_json("right")
    @markdown.TableAlign::None => Json::null()
  }
}

///|
/// Convert Inline to mdast JSON (returns None for soft breaks which are merged)
fn inline_to_json(inline : @markdown.Inline) -> Json? {
  match inline {
    @markdown.Inline::Text(content~, span~) =>
      Some({
        "type": "text",
        "value": ToJson::to_json(content),
        "position": position_to_json(span),
      })
    @markdown.Inline::SoftBreak(span~) =>
      // Represent as text with newline (mdast convention)
      Some({
        "type": "text",
        "value": ToJson::to_json("\n"),
        "position": position_to_json(span),
      })
    @markdown.Inline::HardBreak(span~, ..) =>
      Some({ "type": "break", "position": position_to_json(span) })
    @markdown.Inline::Emphasis(children~, span~, ..) => {
      let inlines : Array[Json] = []
      for child in children {
        match inline_to_json(child) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "emphasis",
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::Strong(children~, span~, ..) => {
      let inlines : Array[Json] = []
      for child in children {
        match inline_to_json(child) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "strong",
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::Strikethrough(children~, span~) => {
      let inlines : Array[Json] = []
      for child in children {
        match inline_to_json(child) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "delete",
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::Code(content~, span~, ..) =>
      Some({
        "type": "inlineCode",
        "value": ToJson::to_json(content),
        "position": position_to_json(span),
      })
    @markdown.Inline::Directive(name~, label~, attributes~, span~) => {
      let attrs : Array[Json] = []
      for attribute in attributes {
        attrs.push({
          "name": ToJson::to_json(attribute.name),
          "value": ToJson::to_json(attribute.value),
        })
      }
      Some({
        "type": "textDirective",
        "name": ToJson::to_json(name),
        "label": ToJson::to_json(label),
        "attributes": Json::array(attrs),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::WikiLink(target~, label~, fragment~, span~) =>
      Some({
        "type": "wikiLink",
        "value": ToJson::to_json(target),
        "data": { "label": ToJson::to_json(label), "fragment": ToJson::to_json(fragment) },
        "position": position_to_json(span),
      })
    @markdown.Inline::Link(children~, url~, title~, span~) => {
      let inlines : Array[Json] = []
      for child in children {
        match inline_to_json(child) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "link",
        "url": ToJson::to_json(url),
        "title": if title.is_empty() {
          Json::null()
        } else {
          ToJson::to_json(title)
        },
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::RefLink(children~, label~, style~, span~) => {
      let inlines : Array[Json] = []
      for child in children {
        match inline_to_json(child) {
          Some(json) => inlines.push(json)
          None => ()
        }
      }
      Some({
        "type": "linkReference",
        "identifier": ToJson::to_json(label),
        "label": ToJson::to_json(label),
        "referenceType": reference_style_to_json(style),
        "children": Json::array(inlines),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::Autolink(url~, is_email~, span~) => {
      let href = if is_email { "mailto:" + url } else { url }
      Some({
        "type": "link",
        "url": ToJson::to_json(href),
        "title": Json::null(),
        "children": Json::array([{ "type": "text", "value": ToJson::to_json(url) }]),
        "position": position_to_json(span),
      })
    }
    @markdown.Inline::Image(alt~, url~, title~, span~) =>
      Some({
        "type": "image",
        "url": ToJson::to_json(url),
        "title": if title.is_empty() {
          Json::null()
        } else {
          ToJson::to_json(title)
        },
        "alt": ToJson::to_json(alt),
        "position": position_to_json(span),
      })
    @markdown.Inline::RefImage(alt~, label~, style~, span~) =>
      Some({
        "type": "imageReference",
        "identifier": ToJson::to_json(label),
        "label": ToJson::to_json(label),
        "referenceType": reference_style_to_json(style),
        "alt": ToJson::to_json(alt),
        "position": position_to_json(span),
      })
    @markdown.Inline::HtmlInline(html~, span~) =>
      Some({
        "type": "html",
        "value": ToJson::to_json(html),
        "position": position_to_json(span),
      })
    @markdown.Inline::FootnoteReference(label~, span~) =>
      Some({
        "type": "footnoteReference",
        "identifier": ToJson::to_json(label),
        "label": ToJson::to_json(label),
        "position": position_to_json(span),
      })
  }
}
