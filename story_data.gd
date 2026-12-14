extends Node

const LINES := {
	"intro_bond": [
		{"who": "You", "text": "My older sister was the best gift my parents ever gave me."},
		{"who": "You", "text": "She was always braiding my hair, listening to my stories, doing crafts. I didn't really need anyone else because I had her."},
	],
	"intro_loss": [
		{"who": "You", "text": "But when we had our last fight, I never got to say I love you one more time."},
		{"who": "You", "text": "I wish I had more time with her..."},
	],
	"flyer": [
		{"who": "Flyer", "text": "MISSED SOMEONE? Return to the past. Bring something that matters."},
	],
	"ignore_flyer": [
		{"who": "You", "text": "Some doors are better left unopened. I keep the words to myself."},
	],
	"present_enter": [
		{"who": "You", "text": "The room is colder than I expected. Three things wait beneath the scanner."},
	],
	"present_return": [
		{"who": "You", "text": "The room is quiet again. If I want to return, I must give up another object."},
	],
	"back_in_present": [
		{"who": "You", "text": "I'm back in the capsule. The room is quiet."},
		{"who": "You", "text": "The pedestal where my object sat is empty."},
	],
	"loop_again": [
		{"who": "Machine", "text": "Another trip requires another object."},
		{"who": "You", "text": "I didn't think I'd have to do this again."},
		{"who": "You", "text": "The present hasn't changed. She's still gone. Nothing I did there carried over."},
	],
	"rules_intro": [
		{"who": "Machine", "text": "Welcome. Before you continue, you must read and accept the terms of use."},
	],
	"rules_list": [
		{"who": "Machine", "text": "Rule one. You can only travel to the past. Your object is linked to a moment that has already happened."},
		{"who": "Machine", "text": "Rule two. You cannot change anything. Whatever you do there will not affect the present."},
		{"who": "Machine", "text": "Rule three. Your time is limited. When it ends, you return, ready or not."},
		{"who": "Machine", "text": "Rule four. You may travel as many times as you wish, as long as you have another object of emotional value that you are willing to give up."},
		{"who": "Machine", "text": "Rule five. The machine runs on an object of emotional value. The object is consumed and cannot be returned."},
		{"who": "Machine", "text": "Rule six. The machine decides how much time your object is worth. You will be told after the scan."},
	],
	"rules_prompt": [
		{"who": "Machine", "text": "Do you understand and agree to adhere to these rules?"},
	],
	"rules_declined": [
		"I step back from the console.",
		"Some doors are better left closed.",
	],
	"rules_accepted": [
		{"who": "Machine", "text": "Thank you. Terms accepted."},
		{"who": "Machine", "text": "Please select one object to give to the machine."},
		{"who": "Machine", "text": "Choose carefully. It cannot be returned."},
	],
	"internal_surprise": [
		{"who": "Me", "text": "I didn't know I had to give something up."},
		"I look at the three things I brought. Each one is a piece of her.",
		"I can't take all of them. I can't even keep one.",
	],
	"object_box_hint": [
		"There's a small box beside the machine. A slot for the object.",
	],
	"object_box_confirm": [
		{"who": "Machine", "text": "Object received. Please step toward the capsule."},
	],
	"scan_start": [
		{"who": "Machine", "text": "Object accepted. Emotional resonance scan beginning."},
	],
	"scan_object_gone": [
		{"who": "Machine", "text": "Scan complete. The object has been consumed."},
	],
	"capsule_enter": [
		{"who": "Machine", "text": "Please enter the capsule. Your visit will be strictly time-limited."},
	],
	"watch_date": [
		{"who": "Watch", "text": "Select date (MM/DD/YYYY)."},
	],
	"time_granted": [
		{"who": "Machine", "text": "Object scanned. Emotional significance detected."},
	],
	"whispered_narration": [
		{"who": "You", "text": "This isn't weird. I just need to remember that I can't change anything. I can only be here."},
	],
	"date_invalid": [
		{"who": "Machine", "text": "That date is invalid. Enter a real date in MM/DD/YYYY format."},
	],
	"fumes": [
		{"who": "Machine", "text": "Temporal transfer starting. Remain still."},
	],
	"time_announce": [
		{"who": "Machine", "text": "Resonance measured. Time granted: %d minutes %d seconds."},
	],
	"past_rule": [
		{"who": "Machine", "text": "You may speak, but you cannot change what has already happened."},
	],
	"sister_hi": [
		{"who": "Sister", "text": "There you are. You look like you've seen a ghost."},
	],
	"say_love": [
		{"who": "You", "text": "I love you. I should have said it more often, but I need you to know."},
		{"who": "Sister", "text": "I know. I love you too."},
	],
	"sit_with": [
		{"who": "Sister", "text": "You don't have to say anything. Just stay a while."},
	],
	"try_change": [
		{"who": "You", "text": "What if we leave now? What if I can stop what's coming?"},
		{"who": "Sister", "text": "You can't carry all of tomorrow on your shoulders."},
	],
	"sister_after": [
		{"who": "Sister", "text": "I'm glad you're here. Let's just have this moment."},
	],
	"hairclip_room": [
		{"who": "You", "text": "She used to leave this everywhere and blame the house for stealing it."},
	],
	"sweater_room": [
		{"who": "You", "text": "Her sweater still smells faintly of laundry soap and home."},
	],
	"painting_room": [
		{"who": "You", "text": "She painted this on a rainy afternoon and insisted the colors were accurate."},
	],
	"time_warning": [
		{"who": "Machine", "text": "Fifteen seconds remain in this visit."},
	],
	"time_up": [
		{"who": "Machine", "text": "The visit has ended. Return to the capsule."},
	],
	"stay_prompt": [
		{"who": "You", "text": "I can go back now, or I can ask the machine for more time."},
	],
	"let_go": [
		{"who": "You", "text": "Goodbye for now. I'll carry this moment with me."},
	],
	"refuse_leave": [
		{"who": "You", "text": "No. I can't leave yet. Please, just a little longer."},
	],
	"return_present": [
		{"who": "You", "text": "The room is quiet again. Nothing here has changed, but I have."},
	],
	"reflection_stuck": [
		{"who": "You", "text": "I wanted to stay where she still existed. The machine could not make that a life."},
	],
	"reflection_closure": [
		{"who": "You", "text": "I finally said the words. They did not change the past, but they were still true."},
	],
	"reflection_unfinished": [
		{"who": "You", "text": "Some things cannot be repaired. I can still choose what I carry forward."},
	],
	"final_question": [
		{"who": "You", "text": "If you had one more moment, what would you say?"},
	],
	"late_closure": [
		{"who": "You", "text": "It took more than one visit to feel ready to let go. I don't think that makes the goodbye any less real."},
	],
	"hairclip_close1": [{"who": "Sister", "text": "Save me the corner piece of toast, okay? That's the best one."}],
	"hairclip_close2": [{"who": "Sister", "text": "I should finish getting ready before the kettle goes cold."}],
	"hairclip_close3": [{"who": "Sister", "text": "Come help me find my other shoe. It was right here."}],
	"sweater_close1": [{"who": "Sister", "text": "Keep the sweater on a little longer. It's chilly in here."}],
	"sweater_close2": [{"who": "Sister", "text": "Come sit before the movie starts without us."}],
	"sweater_close3": [{"who": "Sister", "text": "Share the blanket? There's room if you stop hogging it."}],
	"painting_close1": [{"who": "Sister", "text": "Help me choose where to hang this one, will you?"}],
	"painting_close2": [{"who": "Sister", "text": "Let's get a snack before I start another masterpiece."}],
	"painting_close3": [{"who": "Sister", "text": "I should rinse these brushes before the paint dries."}],
	"teddy_bear_close1": [{"who": "Sister", "text": "Get comfy. The pillow's cooler on the other side."}],
	"teddy_bear_close2": [{"who": "Sister", "text": "I think that bear needs a goodnight pat from both of us."}],
	"teddy_bear_close3": [{"who": "Sister", "text": "Close your eyes for a bit. I'll keep the story going."}],
	"cassette_close1": [{"who": "Sister", "text": "This song's almost over. Pick the next one."}],
	"cassette_close2": [{"who": "Sister", "text": "Turn it up for this part. It's the best bit."}],
	"cassette_close3": [{"who": "Sister", "text": "Keep an eye out. I think the best bad street is coming."}],
	"letter_close1": [{"who": "Sister", "text": "Let me put the pen away before I lose it again."}],
	"letter_close2": [{"who": "Sister", "text": "Stay a minute. I want to show you this silly stamp."}],
	"letter_close3": [{"who": "Sister", "text": "I should finish this while I still remember what I meant to say."}],
}

const CHOICES := {
	"flyer": ["Visit the time machine", "Ignore the flyer"],
	"inspect": ["Bring this", "Put it back"],
	"sister": ["Tell her you love her", "Sit with her", "Try to change what happened"],
	"time_end": ["Let go", "Beg for more time"],
	"rules": ["I understand and agree", "I don't agree"],
	"object_pick": ["Hairclip", "Sweater", "Painting"],
	"object_confirm": ["Give it up", "Keep it"],
	"present_choice": [
		"I'm really happy I did that. I feel like I got closure, and I can finally let her go in a healthy way.",
		"I need more time!! That wasn't enough!",
	],
}

## Ways to talk to her. Each memory has the same six approaches, written for that scene.
const APPROACH_ORDER := ["honest", "playful", "ask", "sorry", "future", "fight", "confide", "surprise", "quiet"]

const APPROACH_TITLES := {
	"honest": "Tell her something true",
	"playful": "Tease her gently",
	"ask": "Ask about her",
	"sorry": "Apologize in advance",
	"future": "Talk about someday",
	"fight": "Pick a fight",
	"confide": "Confess what's weighing on you",
	"surprise": "Say something unexpected",
	"quiet": "Say nothing. Just be here",
}

const EPILOGUES := {
	"honest": "I said something true, and she heard it. That part was always enough.",
	"playful": "We spent it teasing each other. It was the most us thing we could have done.",
	"ask": "I asked her questions I'd never thought to ask. I know her a little better now.",
	"sorry": "I said sorry before I needed to. She forgave me before I could finish.",
	"future": "We made plans for a someday we both knew was ours. I keep those plans anyway.",
	"fight": "We argued. It was small and loud and over fast, and she never stopped caring for a second.",
	"confide": "I told her what I'd been carrying. She took half of it without being asked.",
	"surprise": "I said something completely out of nowhere, and she met me there like it was normal.",
	"quiet": "I said nothing at all. Being near her was the whole conversation.",
}

const HUB := {
	"hairclip": {
		"fight": {
			"lines": [{"who": "You", "text": "Why do you take so long every morning? Some of us have places to be."}, {"who": "Sister", "text": "...Excuse me? I'm making myself presentable for the world. You could try it."}],
			"follow": ["You always do this. You never think about anyone else.", "Okay, fine. Sorry. I'm just grumpy.", "(Take your toast and sulk in the corner.)"],
			"replies": [[{"who": "Sister", "text": "Never? I make you toast. I braid your hair. ...That's not fair, and you know it."}, {"who": "You", "text": "She sets the pin down. The kitchen is very quiet for a moment."}, {"who": "Sister", "text": "Whatever's wrong, I'm still on your side. You don't have to win this one."}], [{"who": "Sister", "text": "Thank you. I'm grumpy before breakfast too. Here. Take the corner piece. It's the good one."}], [{"who": "Sister", "text": "Okay. Sulk. The toast will be warm for exactly three more minutes. I'm just saying."}]],
		},
		"confide": {
			"lines": [{"who": "You", "text": "I've been scared lately. Like something's coming and I can't stop it."}, {"who": "Sister", "text": "Hey. Come here. Whatever it is, we carry it together. Okay?"}],
			"follow": ["Okay.", "I just wanted you to know."],
			"replies": [[{"who": "Sister", "text": "Okay. Now eat something. Scared is easier on a full stomach."}], [{"who": "Sister", "text": "I know. I'm glad you told me. Don't carry it by yourself."}]],
		},
		"surprise": {
			"lines": [{"who": "You", "text": "If you could have any superpower, what would it be?"}, {"who": "Sister", "text": "Finding my other shoe. Instantly. Every single time."}],
			"follow": ["Boring. I'd fly.", "That's honestly the best one."],
			"replies": [[{"who": "Sister", "text": "Fly where? To the grocery store? That's just a very tall commute."}], [{"who": "Sister", "text": "I know. I'm a genius. Pass the toast."}]],
		},
		"honest": {
			"lines": [{"who": "You", "text": "I don't say this enough, but you're my favorite person."}, {"who": "Sister", "text": "...Who are you, and what did you do with my annoying sibling? Don't answer. I'm keeping it."}],
			"follow": ["(Hug her.)", "(Steal the toast to hide my face.)"],
			"replies": [[{"who": "Sister", "text": "Careful, the pins! ...Okay. Five more seconds. I'll allow it."}], [{"who": "Sister", "text": "There it is. Eat your toast, sentimental."}]],
		},
		"playful": {
			"lines": [{"who": "You", "text": "One of your pins is sticking out sideways. Should I call someone?"}, {"who": "Sister", "text": "It is NOT sticking out. It's... architectural. Sit still and I'll prove it."}],
			"follow": ["(Let her prove it.)", "(Hand her the blue pin as a peace offering.)"],
			"replies": [[{"who": "Sister", "text": "See? Perfectly placed. Mostly. Spiritually."}], [{"who": "Sister", "text": "Accepted. You may keep your ears."}]],
		},
		"ask": {
			"lines": [{"who": "You", "text": "What's the best part of your morning?"}, {"who": "Sister", "text": "Honestly? This. The kettle, the quiet, you stealing my toast."}],
			"follow": ["I'll keep stealing it.", "What's the worst part, then?"],
			"replies": [[{"who": "Sister", "text": "Good. I'd miss it if you stopped."}], [{"who": "Sister", "text": "Finding out someone ate the last of the jam. You know who."}]],
		},
		"sorry": {
			"lines": [{"who": "You", "text": "I'm probably going to say something dumb someday. Sorry in advance."}, {"who": "Sister", "text": "Someday? You've been saying dumb things since you could talk. You're pre-forgiven."}],
			"follow": ["Is that a promise?", "Write it down. I want it in writing."],
			"replies": [[{"who": "Sister", "text": "Promise. Cross my heart and my half-done hair."}], [{"who": "Sister", "text": "Fine. Pass me a napkin. 'I forgive you, signed, your very patient sibling.'"}]],
		},
		"future": {
			"lines": [{"who": "You", "text": "Do you think we'll still do breakfast like this when we're old?"}, {"who": "Sister", "text": "We'll be two old people arguing over one slice of toast. I can't wait."}],
			"follow": ["I'll bring the jam.", "You'll still be losing your hairpins."],
			"replies": [[{"who": "Sister", "text": "Deal. And you're making the tea."}], [{"who": "Sister", "text": "Obviously. They'll find them in my museum one day."}]],
		},
		"quiet": {
			"lines": [{"who": "You", "text": "The kettle clicks off. She hums while she pins her hair, and neither of us fills the quiet."}, {"who": "Sister", "text": "You're being weird. ...It's nice, though. Stay."}],
			"follow": [],
			"replies": [],
		},
	},
	"sweater": {
		"fight": {
			"lines": [{"who": "You", "text": "It's mine now. You can't take things back once you've given them away."}, {"who": "Sister", "text": "Given? I never gave you anything. You're wearing MY sweater and I never said you could."}],
			"follow": ["Finders keepers. Deal with it.", "Fine, you can have it. Calm down.", "(Cross your arms and turn the TV up.)"],
			"replies": [[{"who": "Sister", "text": "Finders keepers?! That's your argument?"}, {"who": "You", "text": "She's trying not to smile and failing. She's also a little hurt."}, {"who": "Sister", "text": "Okay. Keep it. But next time, ask. That's all I wanted."}], [{"who": "Sister", "text": "I'm calm. I'm perfectly calm. It's just... my favorite sweater. ...Keep it tonight. Sit. The movie's starting."}], [{"who": "Sister", "text": "Wow. Very mature. ...Fine. I'm only turning it down when the sad dog part comes."}]],
		},
		"confide": {
			"lines": [{"who": "You", "text": "Sometimes I feel like I'm too much. Or not enough."}, {"who": "Sister", "text": "You're exactly enough. And you've got the sweater to prove it."}],
			"follow": ["Thank you.", "Say that again."],
			"replies": [[{"who": "Sister", "text": "Don't thank me. Just keep being you."}], [{"who": "Sister", "text": "You are exactly enough. Said twice. I'll say it a third time for popcorn."}]],
		},
		"surprise": {
			"lines": [{"who": "You", "text": "If the dog in the movie could talk, what would he say?"}, {"who": "Sister", "text": "'Please stop crying on my fur.'"}],
			"follow": ["He'd say thank you for the popcorn.", "He'd spoil the ending."],
			"replies": [[{"who": "Sister", "text": "Correct. Dogs always know who brings snacks."}], [{"who": "Sister", "text": "Spoilers! Shh! I want to be surprised."}]],
		},
		"honest": {
			"lines": [{"who": "You", "text": "I'm glad it's you I get to watch movies with."}, {"who": "Sister", "text": "Aw. Even though I steal the blanket?"}],
			"follow": ["Especially then.", "Even though you talk through the good parts."],
			"replies": [[{"who": "Sister", "text": "Okay, that's the nicest thing anyone's said about my blanket crimes."}], [{"who": "Sister", "text": "I'm adding commentary. It's a service."}]],
		},
		"playful": {
			"lines": [{"who": "You", "text": "Admit it, the sweater was always meant for me."}, {"who": "Sister", "text": "Excuse me, it has MY name on the tag. In marker. I wrote it myself."}],
			"follow": ["Show me the tag.", "Fine. A draw."],
			"replies": [[{"who": "Sister", "text": "See? 'Property of the best sister.' ...Okay, I wrote 'sister,' not 'best.' Details."}], [{"who": "Sister", "text": "A draw. You get Tuesdays and weekends. I get dramatic entrances."}]],
		},
		"ask": {
			"lines": [{"who": "You", "text": "What movie are we watching tonight?"}, {"who": "Sister", "text": "The one with the talking dog. You said you'd be brave this time."}],
			"follow": ["I'll be brave. Probably.", "I'm only here for the popcorn."],
			"replies": [[{"who": "Sister", "text": "I've got tissues if the brave part falls through."}], [{"who": "Sister", "text": "Fair. Share the bowl and I won't judge your crying."}]],
		},
		"sorry": {
			"lines": [{"who": "You", "text": "If I ever act grumpy with you, I want you to know I don't mean it."}, {"who": "Sister", "text": "Everyone gets grumpy. I'll still make room on the couch."}],
			"follow": ["Even when I hog the blanket?", "Thanks. That helps more than you know."],
			"replies": [[{"who": "Sister", "text": "Especially then. The couch has room for two stubborn people."}], [{"who": "Sister", "text": "Hey. That's what I'm here for. Come here, you."}]],
		},
		"future": {
			"lines": [{"who": "You", "text": "Someday I want a place with a couch this big."}, {"who": "Sister", "text": "A big couch, a bigger blanket, and a very small TV. Perfect."}],
			"follow": ["You're invited. Bring snacks.", "Only if the dog movie is mandatory."],
			"replies": [[{"who": "Sister", "text": "I'll bring the snacks and the opinions."}], [{"who": "Sister", "text": "Mandatory, annually. We'll make it a tradition."}]],
		},
		"quiet": {
			"lines": [{"who": "You", "text": "The TV glows. The sweater is warm, and so is the couch. I let myself stay in this moment."}, {"who": "Sister", "text": "You've gone quiet. Is it a cozy quiet or a sleepy quiet? Either way, scoot over."}],
			"follow": [],
			"replies": [],
		},
	},
	"painting": {
		"fight": {
			"lines": [{"who": "You", "text": "You spend all day painting. You never hang out with me."}, {"who": "Sister", "text": "What? I'm right here. ...I'm in the next room, you could just knock."}],
			"follow": ["You always pick painting over me.", "Forget it. I didn't mean it.", "(Walk to the window and watch the rain.)"],
			"replies": [[{"who": "Sister", "text": "...Okay. That actually hurts a little. I didn't know you felt that way."}, {"who": "You", "text": "She puts the brush down. It's the first time I've seen her stop mid-stroke."}, {"who": "Sister", "text": "Come here. Pick a brush. We'll paint something dumb together. No more walls between us."}], [{"who": "Sister", "text": "You meant a little. That's okay. Say it better next time, and I'll listen."}], [{"who": "Sister", "text": "Rain's good for that. Take your time. I'll start on the sky, and you tell me when you're ready."}]],
		},
		"confide": {
			"lines": [{"who": "You", "text": "I hide my drawings because I'm afraid they're bad."}, {"who": "Sister", "text": "They're not bad. They're yours. I hung up the first one, didn't I?"}],
			"follow": ["...You did.", "Can I show you the new one?"],
			"replies": [[{"who": "Sister", "text": "See? Bad art doesn't get taped to my wall."}], [{"who": "Sister", "text": "Yes. Go get it. I'll make space on the wall."}]],
		},
		"surprise": {
			"lines": [{"who": "You", "text": "What if we painted the ceiling like a night sky?"}, {"who": "Sister", "text": "Yes. Glow-in-the-dark stars. I'll get the ladder, you hold it and look nervous."}],
			"follow": ["I'll hold the ladder.", "I'll hold the paint. The ladder is scary."],
			"replies": [[{"who": "Sister", "text": "Perfect. We'll need a taller ladder, though."}], [{"who": "Sister", "text": "Smart. Paint is the hero of this story."}]],
		},
		"honest": {
			"lines": [{"who": "You", "text": "I think your paintings are the best thing in this whole house."}, {"who": "Sister", "text": "Stop it, I'll smudge. ...Thank you. That means more than you think."}],
			"follow": ["It's true.", "Even the potato portrait?"],
			"replies": [[{"who": "Sister", "text": "Okay, okay. Tape it on the wall of fame, then."}], [{"who": "Sister", "text": "ESPECIALLY the potato. That was my breakthrough."}]],
		},
		"playful": {
			"lines": [{"who": "You", "text": "I could paint better than this with my eyes closed."}, {"who": "Sister", "text": "Oh, really? Here. Brush. Eyes closed. I'll hang whatever you make."}],
			"follow": ["(Accept the challenge.)", "(Retreat gracefully.)"],
			"replies": [[{"who": "Sister", "text": "Wonderful. It looks like a sad pancake. I love it. It's going on the fridge."}], [{"who": "Sister", "text": "Wise. The brushes were starting to feel threatened."}]],
		},
		"ask": {
			"lines": [{"who": "You", "text": "What are you painting next?"}, {"who": "Sister", "text": "A little café with a window seat. Rain outside, cake inside. I haven't decided on the cake."}],
			"follow": ["Lemon cake.", "Chocolate. Obviously."],
			"replies": [[{"who": "Sister", "text": "Lemon. Sunny. I like it. You're officially the cake consultant."}], [{"who": "Sister", "text": "Chocolate wins. The cake will be very dramatic."}]],
		},
		"sorry": {
			"lines": [{"who": "You", "text": "Sorry if I ever leave paint on your desk. Or on you."}, {"who": "Sister", "text": "You painted my sleeve last week. I wore it to school anyway. It's modern art now."}],
			"follow": ["I'll clean up next time.", "I'll do it again, probably."],
			"replies": [[{"who": "Sister", "text": "I'll believe it when I see it. But thank you."}], [{"who": "Sister", "text": "I figured. I keep spare sleeves for it."}]],
		},
		"future": {
			"lines": [{"who": "You", "text": "Maybe we could paint a wall together someday. A whole one."}, {"who": "Sister", "text": "A mural? In our own place? Yes. Terrible idea. Do it."}],
			"follow": ["I'll pick the colors.", "You pick the colors. I'll hold the ladder."],
			"replies": [[{"who": "Sister", "text": "Please don't pick purple suns again. ...Actually, do. Pick purple."}], [{"who": "Sister", "text": "Wise. I'll be the artist. You be the structural support."}]],
		},
		"quiet": {
			"lines": [{"who": "You", "text": "We watch the rain slide down the glass. Her brush taps the palette in a slow, steady rhythm."}, {"who": "Sister", "text": "I like that you don't need to fill the silence. Come see the sky I just finished."}],
			"follow": [],
			"replies": [],
		},
	},
	"teddy_bear": {
		"fight": {
			"lines": [{"who": "You", "text": "I'm not tired. And I don't need you here. Go away."}, {"who": "Sister", "text": "...Okay. If that's what you want. I'll sit over here and not be here."}],
			"follow": ["Go. I mean it.", "...Wait. Stay. I'm scared.", "(Pull the blanket over your head.)"],
			"replies": [[{"who": "Sister", "text": "Okay. I'll leave the door open and the nightlight on. That's how it works."}, {"who": "You", "text": "She doesn't go far. I can hear her breathing in the hallway."}], [{"who": "Sister", "text": "I know. Scooch over. I've got you."}], [{"who": "Sister", "text": "Blanket fort. Fine. I'll guard the entrance. Nobody gets in. Not even bedtime."}]],
		},
		"confide": {
			"lines": [{"who": "You", "text": "I'm scared of the dark."}, {"who": "Sister", "text": "Everybody is, a little. That's what the nightlight and the bear and I are for."}],
			"follow": ["Will you stay?", "The bear is scared too."],
			"replies": [[{"who": "Sister", "text": "Until you're asleep. That's the deal."}], [{"who": "Sister", "text": "Then we'll protect him together. Hand me his paw."}]],
		},
		"surprise": {
			"lines": [{"who": "You", "text": "What if the bear is actually a prince?"}, {"who": "Sister", "text": "Under a curse. Only a kiss from a sleepy sibling can break it."}],
			"follow": ["No kissing the bear.", "Let's try it."],
			"replies": [[{"who": "Sister", "text": "Fair. He has standards."}], [{"who": "Sister", "text": "...Nothing happened. He's still a bear. A very good bear."}]],
		},
		"honest": {
			"lines": [{"who": "You", "text": "I'm really glad you're my sister."}, {"who": "Sister", "text": "Me too, boo bug. Now close your eyes before the bear tells on you."}],
			"follow": ["(Hold the bear tighter.)", "(Whisper it again.)"],
			"replies": [[{"who": "Sister", "text": "He says he's glad too. He's a very emotional bear."}], [{"who": "Sister", "text": "I heard you the first time. I'll still hear it the second time."}]],
		},
		"playful": {
			"lines": [{"who": "You", "text": "The bear says you snore."}, {"who": "Sister", "text": "The bear is a liar and a coward. I do not snore. I... breathe loudly."}],
			"follow": ["The bear has proof.", "The bear apologizes."],
			"replies": [[{"who": "Sister", "text": "I demand to see the evidence. ...No, wait, don't record me."}], [{"who": "Sister", "text": "Apology accepted. He may stay on the good pillow."}]],
		},
		"ask": {
			"lines": [{"who": "You", "text": "What did you dream about last night?"}, {"who": "Sister", "text": "I was flying a bathtub over the neighborhood. You were the captain. You were very bossy."}],
			"follow": ["Tell me more about the bathtub.", "Can I be captain again tonight?"],
			"replies": [[{"who": "Sister", "text": "It had a little flag. And snacks. The tub was well stocked."}], [{"who": "Sister", "text": "If you fall asleep, I'll let you steer. It's a deal."}]],
		},
		"sorry": {
			"lines": [{"who": "You", "text": "Sorry I keep you up every night."}, {"who": "Sister", "text": "You don't keep me up. I keep me up. I like watching over you."}],
			"follow": ["That's very brave of you.", "Okay. Keep watching."],
			"replies": [[{"who": "Sister", "text": "I'm a professional. The bear is my deputy."}], [{"who": "Sister", "text": "Always. Until you're asleep, and then a little longer."}]],
		},
		"future": {
			"lines": [{"who": "You", "text": "When I'm bigger, I'll look after you."}, {"who": "Sister", "text": "Will you? Then I'll expect a bedtime story and a cup of tea."}],
			"follow": ["Deal. I'll make the tea.", "I'll tell the story with the bear."],
			"replies": [[{"who": "Sister", "text": "Perfect. I'll be a very demanding customer."}], [{"who": "Sister", "text": "Then the bear and I will be a very attentive audience."}]],
		},
		"quiet": {
			"lines": [{"who": "You", "text": "The nightlight hums. The room is warm. I count her slow breaths until the numbers blur."}, {"who": "Sister", "text": "...Are you still awake? That's okay. I'll stay a bit longer."}],
			"follow": [],
			"replies": [],
		},
	},
	"cassette": {
		"fight": {
			"lines": [{"who": "You", "text": "Can we stop? This music is awful, and you drive too slow."}, {"who": "Sister", "text": "Awful?! I spent two weeks on that tape. And I'm driving the speed limit. Mostly."}],
			"follow": ["Then let me out. I'll walk.", "Okay, it's not awful. I'm just cranky.", "(Stare out the window and say nothing.)"],
			"replies": [[{"who": "Sister", "text": "Where would you walk to? We're on a highway. Sit. I'm not letting you out here."}, {"who": "You", "text": "Her voice is even. She doesn't turn the music off."}, {"who": "Sister", "text": "Be mad if you need to. But skip the part where you leave."}], [{"who": "Sister", "text": "Cranky I can handle. Snacks are in the glove box. Eat, then tell me the real thing."}], [{"who": "Sister", "text": "Okay. We'll let the music talk first."}, {"who": "You", "text": "She turns the volume down a little. Not off."}]],
		},
		"confide": {
			"lines": [{"who": "You", "text": "I'm nervous about growing up. Everything keeps changing."}, {"who": "Sister", "text": "Me too, honestly. But you know what doesn't change? Road trips and bad singing."}],
			"follow": ["Promise?", "Okay. Turn it up."],
			"replies": [[{"who": "Sister", "text": "Promise. Cross my heart and my steering wheel."}], [{"who": "Sister", "text": "That's the spirit. Windows down."}]],
		},
		"surprise": {
			"lines": [{"who": "You", "text": "What if we just kept driving until we hit the ocean?"}, {"who": "Sister", "text": "Then we'd need a longer tape. And more snacks."}],
			"follow": ["I'll bring the snacks.", "I'll pick the next song."],
			"replies": [[{"who": "Sister", "text": "Good. Window seat is mine."}], [{"who": "Sister", "text": "Please. Make it a good one."}]],
		},
		"honest": {
			"lines": [{"who": "You", "text": "Thank you for making this for me. It's the best present."}, {"who": "Sister", "text": "You haven't even heard track seven yet. It's a gamble."}],
			"follow": ["I'll love it anyway.", "Play track seven. Now."],
			"replies": [[{"who": "Sister", "text": "Good. Because I'll be singing it whether you like it or not."}], [{"who": "Sister", "text": "Brave. Okay. Prepare for terrible harmonies."}]],
		},
		"playful": {
			"lines": [{"who": "You", "text": "Your drumming on the wheel is out of tempo."}, {"who": "Sister", "text": "It's a rhythm only I can hear. It's very advanced. Keep your eyes on the road. Oh wait, that's me."}],
			"follow": ["(Offer to be her backup drummer.)", "(Switch to air guitar.)"],
			"replies": [[{"who": "Sister", "text": "Backup drummers don't get solos. But you get a free snack."}], [{"who": "Sister", "text": "Wonderful. The band is complete. Hit the chorus."}]],
		},
		"ask": {
			"lines": [{"who": "You", "text": "Where are we driving to?"}, {"who": "Sister", "text": "Nowhere in particular. The long way home. I wanted to hear the whole tape with you."}],
			"follow": ["Take the scenic route.", "I could drive like this forever."],
			"replies": [[{"who": "Sister", "text": "Obviously. I know all the best bad streets."}], [{"who": "Sister", "text": "Same. Though I'd need more snacks for forever."}]],
		},
		"sorry": {
			"lines": [{"who": "You", "text": "If I ever skip your calls, I'm sorry. I'm just bad at it."}, {"who": "Sister", "text": "You answer when it counts. And I know where you live."}],
			"follow": ["That's comforting and a little scary.", "I'll call more."],
			"replies": [[{"who": "Sister", "text": "It's love. Mostly love."}], [{"who": "Sister", "text": "Good. I'll pick up on the first ring. I might even sing at you."}]],
		},
		"future": {
			"lines": [{"who": "You", "text": "We should take a long road trip someday. Just us and the tapes."}, {"who": "Sister", "text": "Yes. A cooler of snacks, a big map, and a car that doesn't rattle. We'll make a new tape for each state."}],
			"follow": ["I'll make the track list.", "I'll navigate. Probably."],
			"replies": [[{"who": "Sister", "text": "Don't you dare put anything slow on it. ...Okay, one slow song."}], [{"who": "Sister", "text": "Probably? Bold. We'll get lost beautifully."}]],
		},
		"quiet": {
			"lines": [{"who": "You", "text": "The tape hisses, the sun slides along the dashboard, and the road hums beneath us."}, {"who": "Sister", "text": "Turn it up for the next one. It's the part where it all comes together."}],
			"follow": [],
			"replies": [],
		},
	},
	"letter": {
		"fight": {
			"lines": [{"who": "You", "text": "Who are you writing to all the time? Is it more important than me?"}, {"who": "Sister", "text": "It's not a contest. ...Why are you upset? You can ask me anything."}],
			"follow": ["Then why don't you ever write to me?", "Never mind. I'm being silly.", "(Turn away and stare at the shelves.)"],
			"replies": [[{"who": "Sister", "text": "Because I'm saving it. I want it to be right. ...Okay, that sounded better in my head. It's coming. I promise."}], [{"who": "Sister", "text": "You're not silly. Sit by me. I'll read you the first line."}], [{"who": "Sister", "text": "I'll wait. Come back when you're ready. The pen isn't going anywhere."}]],
		},
		"confide": {
			"lines": [{"who": "You", "text": "I miss you when you're gone, even when you're in the next room."}, {"who": "Sister", "text": "That's the nicest and most dramatic thing you've said all day. I'm writing it down."}],
			"follow": ["Don't write that down.", "Write it down."],
			"replies": [[{"who": "Sister", "text": "Too late. It's on the list. Item four: 'Be nice to my sibling.'"}], [{"who": "Sister", "text": "'Dear Future: they missed me from the next room. I win.'"}]],
		},
		"surprise": {
			"lines": [{"who": "You", "text": "What if you wrote a letter to the moon?"}, {"who": "Sister", "text": "Dear Moon: you've looked tired lately. Love, someone with a pen."}],
			"follow": ["Add 'sleep more.'", "Mail it."],
			"replies": [[{"who": "Sister", "text": "Done. P.S. It's a moon thing."}], [{"who": "Sister", "text": "The mailbox is on the corner. The moon replies by tomorrow."}]],
		},
		"honest": {
			"lines": [{"who": "You", "text": "Whatever you're writing, I hope you know how much you matter to me."}, {"who": "Sister", "text": "I'm writing a lot of things. That's in the pile now. Thank you."}],
			"follow": ["Add it to the letter.", "Write me one back."],
			"replies": [[{"who": "Sister", "text": "'P.S. You matter too.' Done. Don't read it yet."}], [{"who": "Sister", "text": "I will. It might be messy. Do you promise to keep it?"}]],
		},
		"playful": {
			"lines": [{"who": "You", "text": "Is that a love letter? Should I tell the mailbox?"}, {"who": "Sister", "text": "It's a very serious letter. The mailbox is bound by secrecy."}],
			"follow": ["I'll guard the mailbox.", "Read me the first line."],
			"replies": [[{"who": "Sister", "text": "Guard it well. There may be bribery. Cookies."}], [{"who": "Sister", "text": "'Dear Future.' That's all you get. Out of my business."}]],
		},
		"ask": {
			"lines": [{"who": "You", "text": "Who's the letter for?"}, {"who": "Sister", "text": "A friend. And then another one. For you, someday. It's not done yet. I want it to be right."}],
			"follow": ["I'll wait for it.", "Can I have a hint?"],
			"replies": [[{"who": "Sister", "text": "It'll be worth the wait. Probably. I'm very slow."}], [{"who": "Sister", "text": "Hint: it's long. And your name is on it. That's all."}]],
		},
		"sorry": {
			"lines": [{"who": "You", "text": "Sorry for the times I'm hard to talk to."}, {"who": "Sister", "text": "You're not hard. You just take your time. So do I. We're a very slow pair."}],
			"follow": ["Slow is okay.", "I'll try to say more."],
			"replies": [[{"who": "Sister", "text": "Slow is how the best letters get written."}], [{"who": "Sister", "text": "Whenever you're ready. I'll be here with a pen."}]],
		},
		"future": {
			"lines": [{"who": "You", "text": "Maybe someday we'll write letters to each other, even when we live far apart."}, {"who": "Sister", "text": "Real ones. With stamps. And pressed flowers. And drama."}],
			"follow": ["I'll write back every week.", "I'll send you a terrible drawing."],
			"replies": [[{"who": "Sister", "text": "Every week? That's a lot of stamps. I accept."}], [{"who": "Sister", "text": "Please. I'll frame it next to the potato painting."}]],
		},
		"quiet": {
			"lines": [{"who": "You", "text": "The lamp hums. The pen scratches in slow loops. I wonder how many words she's saved for me."}, {"who": "Sister", "text": "Don't read over my shoulder. ...But you can stay and listen. I like the company."}],
			"follow": [],
			"replies": [],
		},
	},
}

const ENDING_TITLES := {
	"unspoken": "The Words I Kept",
	"closure_hairclip": "A Morning to Keep",
	"closure_sweater": "The Warmth That Stayed",
	"closure_painting": "Still Her Favorite",
	"closure_teddy_bear": "Until I Fell Asleep",
	"closure_cassette": "The Song Isn't Gone",
	"closure_letter": "The Letter I Carried",
	"stuck": "Insufficient Fuel",
}

const ENDINGS := {
	"unspoken": [
		{"who": "Narration", "text": "I never went back. The words remain unspoken, but the memory is mine to keep."},
	],
	"closure_hairclip": [
		{"who": "Narration", "text": "I didn't change anything. But I got to hear her laugh again."},
		{"who": "Narration", "text": "I can carry that with me. I can let her go."},
	],
	"closure_sweater": [
		{"who": "Narration", "text": "She chased me around her room over a sweater. Then she let me keep it."},
		{"who": "Narration", "text": "The sweater is gone, but the warmth isn't."},
	],
	"closure_painting": [
		{"who": "Narration", "text": "She kept it. All this time, I thought she hadn't."},
		{"who": "Narration", "text": "It's okay to let it go now. It already did what it was supposed to do."},
	],
	"closure_teddy_bear": [
		{"who": "Narration", "text": "I was small, and she stayed until I slept."},
		{"who": "Narration", "text": "That's enough. I think that's what she'd want me to remember."},
	],
	"closure_cassette": [
		{"who": "Narration", "text": "I sang in a car with my sister. It was loud and terrible and perfect."},
		{"who": "Narration", "text": "The tape is gone. The song isn't."},
	],
	"closure_letter": [
		{"who": "Narration", "text": "I never read what she wrote. Maybe I don't need to."},
		{"who": "Narration", "text": "I know what it said. I can finally put it down."},
	],
	"stuck": [
		{"who": "Narration", "text": "The pedestals are empty. I have nothing left to give."},
		{"who": "Machine", "text": "Insufficient fuel."},
		{"who": "You", "text": "There has to be something. Anything."},
		{"who": "Narration", "text": "I stand there, wishing I'd stopped sooner. I couldn't leave her behind, even when time was up."},
	],
}

const OBJECT_MEMORIES := {
	"hairclip": ["She wore this silver clip on our rainy walks and always let me borrow it when my hair fell in my eyes."],
	"sweater": ["Her oversized sweater was her favorite on cold movie nights. She'd wrap an arm around me and call it our blanket."],
	"painting": ["We painted this together when I was little. The colors ran together, but she hung it up like a masterpiece."],
	"teddy_bear": ["I hugged this teddy bear every night until she fell asleep beside me."],
	"cassette": ["We recorded a terrible song on this cassette and played it until the tape wore out."],
	"letter": ["She wrote this letter when we were apart, but I could never bring myself to read it."],
}

const OBJECT_NAMES := {
	"hairclip": "Hairclip",
	"sweater": "Sweater",
	"painting": "Painting",
	"teddy_bear": "Teddy Bear",
	"cassette": "Custom Cassette",
	"letter": "Handwritten Letter",
}

const OBJECT_IMAGE_PATHS := {
	"hairclip": "res://assets/hairclip.png",
	"sweater": "res://assets/sweater.svg",
	"painting": "res://assets/sisters.jpg",
	"teddy_bear": "res://assets/teddy_bear.png",
	"cassette": "res://assets/audio_cassette.png",
	"letter": "res://assets/letter_writing.png",
}

const OBJECT_DATES := {
	"hairclip": "09/12/2004",
	"sweater": "12/18/2005",
	"painting": "06/03/2003",
	"teddy_bear": "07/21/2001",
	"cassette": "08/15/2006",
	"letter": "10/04/2007",
}

const SCENES := {
	"hairclip": {
		"setting": [{"who": "You", "text": "Shampoo and toast. I'm in the kitchen. She's at the table with her hair half done and pins in her mouth."}],
		"sister_open": [{"who": "Sister", "text": "There you are. You look like you've seen a ghost."}],
		"choices": ["I love you.", "Sit down and share her breakfast.", "Ask her to promise to take care of herself.", "Snap at her: \"You're always in the way.\""],
		"branches": [
			[{"who": "You", "text": "I love you."}, {"who": "Sister", "text": "...I know, dummy. I love you too."}, {"who": "You", "text": "Her hairclip slips out when she laughs. I catch it."}],
			[{"who": "You", "text": "I sit and steal a corner of toast. She braids my hair, crooked as always."}, {"who": "Sister", "text": "Stop fidgeting."}, {"who": "You", "text": "It's the most ordinary morning. It's perfect."}],
			[{"who": "You", "text": "Promise me you'll take care of yourself. Okay? Please."}, {"who": "Sister", "text": "Okay? I promise. Why do you look like you're about to cry?"}, {"who": "You", "text": "It won't change anything. I know that. I said it anyway."}],
			[{"who": "You", "text": "You're always in the way. I need the table."}, {"who": "Sister", "text": "...Wow. Good morning to you too. Sit. The toast is getting cold, and so is your mood."}, {"who": "You", "text": "She doesn't fight back. She just slides a plate across to me. I feel terrible."}],
		],
		"end_line": [{"who": "You", "text": "The edges of the kitchen begin to blur."}],
	},
	"sweater": {
		"setting": [{"who": "You", "text": "Laundry soap and warm lamplight. It's movie night in the living room, and I'm wearing her sweater."}],
		"sister_open": [{"who": "Sister", "text": "Have you seen my sweater?? I can't find it anywhere!"}],
		"choices": ["Okay, okay. I have it. I'm sorry.", "Laugh quietly. I remember this night.", "Nope. Never seen it. Run!", "Stop her: \"Quit accusing me!\""],
		"branches": [
			[{"who": "You", "text": "I'm sorry. Here."}, {"who": "You", "text": "I pull it off and hand it to her."}, {"who": "Sister", "text": "I knew it! ...Fine. Keep it. It looks better on you."}],
			[{"who": "You", "text": "I remember this sweater."}, {"who": "Sister", "text": "Wait, why are you wearing it?! Give it back!"}, {"who": "You", "text": "She lunges. I dodge. We both laugh."}, {"who": "Sister", "text": "Ugh, fine. Keep it. It looks better on you."}],
			[{"who": "You", "text": "Nope! Never seen it!"}, {"who": "Sister", "text": "It's on your BACK! Get back here!"}, {"who": "You", "text": "I run laps around the couch. She tackles me into the cushions, laughing."}, {"who": "Sister", "text": "Fine. You win. Keep it."}],
			[{"who": "You", "text": "Stop accusing me! You always blame me for everything!"}, {"who": "Sister", "text": "Blame you? It's on your BACK!"}, {"who": "You", "text": "We stare at each other. Then we both burst out laughing."}],
		],
		"end_line": [{"who": "You", "text": "The lamplight softens. The room starts to fade."}],
	},
	"painting": {
		"setting": [{"who": "You", "text": "Paint and pencil shavings. Rain on the window. My old painting is taped above her desk. She kept it."}],
		"sister_open": [{"who": "Sister", "text": "Oh, hey. I was just looking at this. It's still my favorite."}],
		"choices": ["It's mine too!", "Ask why she kept it.", "Say nothing and look at it with her.", "Say the painting is embarrassing and should come down."],
		"branches": [
			[{"who": "You", "text": "It's mine too!"}, {"who": "Sister", "text": "Gosh, you really thought you were an artist, huh?"}, {"who": "You", "text": "She remembers everything I ever made."}],
			[{"who": "You", "text": "Why did you keep it? It isn't even good."}, {"who": "Sister", "text": "It's yours. That's what makes it good."}, {"who": "You", "text": "I never knew. I thought she'd forgotten it."}],
			[{"who": "You", "text": "We stand together for a long time, looking at crooked colors."}, {"who": "You", "text": "It's the quietest start. It might be the one that matters most."}],
			[{"who": "You", "text": "Honestly? It's kind of embarrassing. You should take it down."}, {"who": "Sister", "text": "Embarrassing? It's the best thing on my wall. Try again."}, {"who": "You", "text": "She says it lightly, but she steps in front of it like a guard."}],
		],
		"end_line": [{"who": "You", "text": "The colors begin to run together. The room fades."}],
	},
	"teddy_bear": {
		"setting": [{"who": "You", "text": "Baby powder and a nightlight. I'm small again, hugging my teddy bear."}],
		"sister_open": [{"who": "Sister", "text": "Can't sleep? Move over."}],
		"choices": ["I can sleep. (Secretly want her beside you.)", "Ask her to stay until I fall asleep.", "Ask her to tell me a story.", "Shout that you hate bedtime."],
		"branches": [
			[{"who": "You", "text": "I can sleep."}, {"who": "Sister", "text": "You're always trying to act older than you are. Scooch over, boo bug."}, {"who": "You", "text": "She hasn't called me that in years."}],
			[{"who": "You", "text": "Will you stay?"}, {"who": "Sister", "text": "Always. Well, until you fall asleep."}, {"who": "You", "text": "I fight sleep for as long as I can."}],
			[{"who": "Sister", "text": "Once upon a time, two sisters found a bear in the woods..."}, {"who": "You", "text": "She makes it up as she goes. It's a terrible story. I love it."}],
			[{"who": "You", "text": "I hate bedtime! I hate it!"}, {"who": "Sister", "text": "I know. Everybody does. Loud is okay, boo bug. Just not too loud. Mum's asleep."}, {"who": "You", "text": "I cry a little. She just holds on."}],
		],
		"end_line": [{"who": "You", "text": "The nightlight flickers. The room starts to fade."}],
	},
	"cassette": {
		"setting": [{"who": "You", "text": "Warm dashboard and vanilla air freshener. She's driving, one hand on the wheel, one hand on the tape deck."}],
		"sister_open": [{"who": "Sister", "text": "I made this for you. Don't laugh at the track order."}],
		"choices": ["WOAH! Turn it up!", "Sing along with the tape.", "Ask her why she made it.", "Switch the music off."],
		"branches": [
			[{"who": "You", "text": "WOAH! THIS IS AMAZING! TURN IT UP!"}, {"who": "Sister", "text": "You like it?? Okay then! Volume up!"}, {"who": "You", "text": "I turn it up."}],
			[{"who": "You", "text": "We belt the chorus at every red light. We're terrible. We don't care."}, {"who": "You", "text": "I wish the song would never end."}],
			[{"who": "You", "text": "Why did you make it?"}, {"who": "Sister", "text": "So you'd have something when I wasn't around."}, {"who": "You", "text": "I look out the window so she won't see my face."}],
			[{"who": "You", "text": "I switch it off."}, {"who": "Sister", "text": "...Okay. Was it the music or the day? You can tell me."}, {"who": "You", "text": "I don't say anything. She leaves the radio off and drives, one hand on the wheel and one on my shoulder."}],
		],
		"end_line": [{"who": "You", "text": "The music stretches thin. The road fades to white."}],
	},
	"letter": {
		"setting": [{"who": "You", "text": "Ink and old paper. She's at her desk in the evening glow, writing, her handwriting loopy and slanted."}],
		"sister_open": [{"who": "Sister", "text": "Oh! Don't read over my shoulder."}],
		"choices": ["I love you.", "Ask what she's writing.", "Sit on the bed and wait quietly.", "Grab the letter: \"Is that mine? Give it!\""],
		"branches": [
			[{"who": "You", "text": "I love you."}, {"who": "Sister", "text": "...Is that a trick? Okay. I love you too. Now go, I'm almost done."}, {"who": "You", "text": "I smile. I can't help it."}],
			[{"who": "You", "text": "What are you writing?"}, {"who": "Sister", "text": "A letter to a friend. And then another one, for you. Not yet. You'll get it someday."}, {"who": "You", "text": "I already have it. I just didn't know how to read it."}],
			[{"who": "You", "text": "I watch her pen move across the paper. The scratching is the only sound."}, {"who": "You", "text": "I could stay here forever."}],
			[{"who": "You", "text": "Is that for me? Give it."}, {"who": "Sister", "text": "Hey! Not yet! ...Let go, you'll rip it. I'll give it to you when it's ready. I promise."}, {"who": "You", "text": "I let go. My hands are a little shaky."}],
		],
		"end_line": [{"who": "You", "text": "The ink starts to blur. The desk lamp fades out."}],
	},
}

const WATCH_DATE_LABEL := "Select date (MM/DD/YYYY)"
