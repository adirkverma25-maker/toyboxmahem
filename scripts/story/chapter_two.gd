extends RefCounted

const TITLE := "Take two"
const WEATHER := "fall"
const COINS := 75
const SCRAP := "Behind the director's chair — “Six seconds of tape. To make room for WELCOME BACK I cut out my laugh. It was a good laugh. Little squeak on the end.”"
const SCENES := [["Places", "Projected Bolt|Happy to go! Happy to go! Happy to go!", "You|He only said that once.", "Panic|When?", "You|I asked if he wanted ice cream."],
		["The edit", "Encore|They're calmer if they hear cheering.", "You|Have you asked them?", "Projector|[The end of the tape flicks against the reel.]"]]
const BEATS := [
	{"at": Vector3(0, 15, 0), "kit": ["medium", "repeater", "cloak", "", ""], "steps": [["cloak", "Cross the red light unseen", Vector3(0, 1, -5), 1, "Panic|Depends who’s editing."],
		["walk", "Slip through the baths", Vector3(4, 1, -7), 1, "You|There’s a reel under the floor."]], "set": "FORUM"},
	{"at": Vector3(0, 18, -19), "kit": ["medium", "repeater", "cloak", "explosiveMine", "pyroGrenade"], "steps": [["shot", "Release the first reel", Vector3(-5, 2, -6), 1, "Panic|Here comes a thief!"],
		["explosiveMine", "Mine the collection tile", Vector3(-3, 1, 1), 1, "Tape|Keep one display model."],
		["shot", "Free the second reel", Vector3(4, 2, -6), 1, "Tape|Pack all others for collection."],
		["pyroGrenade", "Protect the collection tile", Vector3(3, 1, -2), 1, "Encore|Which one?"],
		["shot", "Recover the final outtake", Vector3(0, 2, -6), 1, "Encore|Which one?"],
		["defend", "Repel the film thieves", Vector3(0, 1, -4), 2, "Director|Quiet, please!"]], "set": "TEMPLE CINEMA"},
	{"at": Vector3(17, 16, 19), "kit": ["medium", "popcornPopper", "vortex", "", ""], "steps": [["shot", "Trip the left glove", Vector3(-3, 2, -6), 3, "Director|Cut!"],
		["shot", "Trip the right glove", Vector3(3, 2, -6), 3, "Panic|Get them out of that chair!"],
		["vortex", "Clear the director’s chair", Vector3(0, 1, -3), 1, "Panic|Actually, let’s hear the room."]], "boss": "clap", "set": "THE SECOND ASSISTANT"},
	{"at": Vector3(17, 16, 19), "kit": ["medium", "jackBlaster", "shield", "", ""], "steps": [["shot", "Ring the bell between claps", Vector3(0, 2, -6), 2, "Bolt|…ninety-six, ninety-seven. Hello?"]], "boss": "clap", "set": "FINAL TAKE"},
	{"at": Vector3(17, 16, 19), "kit": ["medium", "jackBlaster", "shield", "", ""], "steps": [["choice", "Who hears the feed?", Vector3(0, 1, -3), 1, "Bolt|I can hear you!"]], "choice": ["channel", "OPEN CHANNEL", "PRIVATE LINE", "open", "private"], "set": "SOUND DESK"},
]
