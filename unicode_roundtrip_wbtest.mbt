///|
test "reported Unicode diff loss round-trips" {
  let old = "😀🚀\n🚀🧪ba猫b猫\n😀"
  let target = " 🧪😀🚀猫 猫 \na"
  let before = Delta::new().insert_plain(old)
  let after = Delta::new().insert_plain(target)
  let edits = fast_diff_main(old, target, true, true)
  assert_true(fast_edits_reconstruct(edits, old, target))
  assert_eq(before.apply(before.diff(after)), after)
  let patch = Delta::parse_json(before.diff(after).stringify())
  assert_eq(before.apply(patch), after)

  let bold = Json::object({ "bold": Json::boolean(true) })
  let formatted_before = Delta::new()
    .insert_plain("😀🚀\n")
    .insert_text("🚀🧪ba", bold)
    .insert_plain("猫b猫\n😀")
  let formatted_after = Delta::new()
    .insert_text(" 🧪😀", bold)
    .insert_plain("🚀猫 猫 \na")
  assert_eq(
    formatted_before.apply(formatted_before.diff(formatted_after)),
    formatted_after,
  )
}

///|
test "diff round-trips short Unicode documents" {
  let parts = ["a", "😀", "🚀", "猫"]
  let texts = [""]
  for a in parts {
    texts.push(a)
    for b in parts {
      texts.push(a + b)
      for c in parts {
        texts.push(a + b + c)
      }
    }
  }
  for old in texts {
    for target in texts {
      let before = Delta::new().insert_plain(old)
      let after = Delta::new().insert_plain(target)
      assert_eq(before.apply(before.diff(after)), after)
    }
  }
}

///|
test "diff round-trips varied Unicode documents" {
  let parts = [
    "a", "b", "😀", "🚀", "🧪", "猫", " ", "\n", "e\u{0301}", "👨‍👩‍👧",
    "\u{0000}",
  ]
  let mut state = 1234567L
  for _ in 0..<3000 {
    state = state * 48271L % 2147483647L
    let old_length = state.to_int() % 22
    state = state * 48271L % 2147483647L
    let target_length = state.to_int() % 22
    let old_builder = StringBuilder()
    let target_builder = StringBuilder()
    for _ in 0..<old_length {
      state = state * 48271L % 2147483647L
      old_builder.write_string(parts[state.to_int() % parts.length()])
    }
    for _ in 0..<target_length {
      state = state * 48271L % 2147483647L
      target_builder.write_string(parts[state.to_int() % parts.length()])
    }
    let before = Delta::new().insert_plain(old_builder.to_string())
    let after = Delta::new().insert_plain(target_builder.to_string())
    let patch = before.diff(after)
    assert_eq(before.apply(patch), after)
    assert_eq(before.apply(Delta::parse_json(patch.stringify())), after)
  }
}

///|
test "diff round-trips Unicode with formatting and embeds" {
  let parts = ["a", "😀", "🚀", "猫", "\n"]
  let plain = empty_attributes()
  let bold = Json::object({ "bold": Json::boolean(true) })
  let embed = Json::object({ "image": Json::string("example.png") })
  let mut state = 7654321L
  for _ in 0..<1000 {
    let before = Delta::new()
    let after = Delta::new()
    for document in [before, after] {
      state = state * 48271L % 2147483647L
      let count = state.to_int() % 12
      for _ in 0..<count {
        state = state * 48271L % 2147483647L
        let choice = state.to_int() % (parts.length() + 1)
        state = state * 48271L % 2147483647L
        let attrs = if state.to_int() % 2 == 0 { plain } else { bold }
        if choice == parts.length() {
          ignore(document.insert_embed(embed, attrs))
        } else {
          ignore(document.insert_text(parts[choice], attrs))
        }
      }
    }
    assert_eq(before.apply(before.diff(after)), after)
  }
}
