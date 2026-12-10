init_input = ->

	$(".nano").nanoScroller()

	# populate the generator pane
	for generator in ngens
		$("#generators").append("<div class='generator' id='#{generator.name}'></div>")
		$("##{generator.name}").append('<div class="generator-info"></div>')
		# Missing PNGs map to existing art until dedicated assets ship.
		generator_images =
			daycare: "reserve.png"
			reserve: "reserve.png"
			farm: "farm.png"
			fountain: "fountain.png"
			cave: "planet.png"
			trench: "planet.png"
			arceus: "arceus.png"
			rngabuser: "rngabuser.png"
			cloninglab: "great_goomy.png"
			church: "fountain.png"
			gcminer: "great_goomy.png"
			photoncollider: "planet.png"
		img = generator_images[generator.name] or "#{generator.name}.png"
		$("##{generator.name}").css({
			"background-image": "url('img/#{img}')"
			"background-size": "100% 100%"
			"background-position": "center"
			"background-repeat": "no-repeat"
		})
		$("##{generator.name} .generator-info").append("<span class='generator-count' id='#{generator.name}_count'></span><br />
			Next: <span class='generator-cost' id='#{generator.name}_cost'>#{reprnum(generator.base_cost, "en-US", "short")}</span>")

	if $(window).width() >= 1024
		for generator in generators
			$("##{generator.name}").click(((name) -> (() -> gens[name].buy(1)))(generator.name))
	# if on a mobile platform, clicking on tooltips shouldn't autobuy.

	$("#goomy_container").mousedown (e) ->
		plus_marker = new PlusMarker("+#{reprnum(Math.floor(basedata.click()))}", e.clientX - 10 + Math.random() * 20, e.clientY - 10 + Math.random() * 20)

	$("#goomy_container").contextmenu( -> return false)

	$("#goomy_container").mousedown ->
		$("#great_goomy").css("width", "96%")
		$("#great_goomy").css("top", "2%")

	$("#goomy_container").mouseup ->
		$("#great_goomy").css("width", "100%")
		$("#great_goomy").css("top", "0%")

	copy_export_save_string = ->
		field = $("#export_save_string")[0]
		text = "" + $("#export_save_string").val()
		btn = $("#export_copy_button")
		show_copied = ->
			btn.text("Copied!")
			btn.addClass("copied")
			window.clearTimeout(btn.data("copyTimer"))
			btn.data("copyTimer", window.setTimeout(->
				btn.text("Copy")
				btn.removeClass("copied")
			, 1600))
		fail_copy = ->
			btn.text("Copy failed")
			window.clearTimeout(btn.data("copyTimer"))
			btn.data("copyTimer", window.setTimeout(->
				btn.text("Copy")
			, 1600))
		if !text
			fail_copy()
			return
		done = false
		if window.navigator && window.navigator.clipboard && window.navigator.clipboard.writeText
			window.navigator.clipboard.writeText(text).then(->
				show_copied()
			).catch(->
				# Fall through to legacy select+copy.
				try
					field.focus()
					field.select()
					field.setSelectionRange(0, text.length)
					if document.execCommand("copy")
						show_copied()
					else
						fail_copy()
				catch err
					fail_copy()
			)
			done = true
		if !done
			try
				field.focus()
				field.select()
				if field.setSelectionRange
					field.setSelectionRange(0, text.length)
				if document.execCommand("copy")
					show_copied()
				else
					fail_copy()
			catch err
				fail_copy()

	$("#export_save_button").click ->
		# Keep modal string identical to localStorage (custom b64), so Import can paste it back.
		save_to_local_storage()
		a = window.localStorage["gc2.savefile"]
		$("#import_save").hide()
		$("#export_copy_button").text("Copy").removeClass("copied")
		$("#export_save").show()
		$("#export_save_string").val(a)
		$("#export_qr_code")[0].getContext("2d").clearRect(0, 0, 200, 200)
		$("#export_qr_code").qrcode({ text: a })

	$("#export_copy_button").click ->
		copy_export_save_string()

	$("#import_save_button").click ->
		$("#export_save").hide()
		$("#import_save_error").hide().text("")
		$("#import_save_string").val("")
		$("#import_save").show()
		$("#import_save_string").focus()

	$("#import_save_confirm").click ->
		raw = ("" + $("#import_save_string").val()).replace(/^\s+|\s+$/g, "")
		if raw == ""
			$("#import_save_error").text("Paste a save string first.").show()
			return
		try
			b64 = null
			sstr = null
			if raw.indexOf("0.10||") == 0 or raw.indexOf("0.05||") == 0
				sstr = raw
				b64 = sstr_to_b64(sstr)
			else
				b64 = raw
				sstr = b64_to_sstr(b64)
			save_data = import_save(sstr)
			if not save_data
				throw "Unsupported or invalid save format."
			window.localStorage["gc2.savefile"] = b64
			window.location.reload()
		catch err
			msg = if err and err.message then err.message else ("" + err)
			$("#import_save_error").text("Could not import save: " + msg).show()

	$("#reset_save_button").click ->
		$("#export_save").hide()
		$("#import_save").hide()
		$("#reset_save").show()

	$("#reset_save_close").click ->
		$("#reset_save").hide()

	$("#reset_save_confirm").click ->
		# Hard wipe: clear save, restore first-visit runtime, then reload like Import.
		try
			basedata.reset_everything()
		catch err
			# Continue with storage clear even if runtime reset hits an edge case.
		try
			if window.localStorage and window.localStorage.removeItem
				window.localStorage.removeItem("gc2.savefile")
			else if window.localStorage
				window.localStorage["gc2.savefile"] = ""
		catch err
			try
				window.localStorage["gc2.savefile"] = ""
			catch err2
				# Storage may be unavailable; reload still restarts UI defaults.
		try
			# Persist an empty/fresh save so autosave cannot revive wiped progress.
			save_to_local_storage()
		catch err
			# Ignore; removeItem already cleared the prior save.
		window.location.reload()

	$("#about_close").click -> $("#about").hide()
	$("#export_close").click -> $("#export_save").hide()
	$("#import_save_close").click ->
		$("#import_save_error").hide().text("")
		$("#import_save").hide()
