package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Admin song list (ADMIN button or F7 outside a song): play any song on any difficulty,
 * unlock everything, turn botplay / practice on.
 * Arrows / swipe pad: up-down picks a song, left-right the difficulty, A plays, B goes back.
 * Tapping a song selects it, tapping it again plays it.
 */
class AdminPanelState extends MusicBeatState
{
	var songs:Array<AdminPort.AdminSong> = [];
	var rows:Array<FlxText> = [];
	var cur:Int = 0;
	var diff:Int = 0;
	var scroll:Float = 0;
	var diffText:FlxText;
	var topBoxes:Array<FlxSprite> = [];
	var topTexts:Array<FlxText> = [];
	var topLabels:Array<Void->String> = [];
	var topActions:Array<Void->Void> = [];

	static inline var LIST_Y = 190;
	static inline var ROW_H = 54;
	static var lastCur:Int = 0;

	override function create()
	{
		FlxG.mouse.visible = true;
		songs = AdminPort.songs();
		cur = lastCur < songs.length ? lastCur : 0;

		add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF14141F));

		for (i in 0...songs.length)
		{
			var t = new FlxText(0, 0, FlxG.width, songs[i].name.toUpperCase(), 36);
			t.setFormat(null, 36, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			t.borderSize = 2;
			add(t);
			rows.push(t);
		}

		// header drawn over the list
		add(new FlxSprite().makeGraphic(FlxG.width, LIST_Y - 10, 0xFF14141F));
		var title = new FlxText(0, 12, FlxG.width, 'ADMIN - PLAY ANY SONG', 36);
		title.setFormat(null, 36, FlxColor.YELLOW, CENTER, OUTLINE, FlxColor.BLACK);
		add(title);

		topButton(0, function() return 'UNLOCK ALL', function()
		{
			AdminPort.unlockAll();
			AdminUnlock.flashMessage('EVERYTHING UNLOCKED');
		});
		topButton(1, function() return 'BOTPLAY: ' + (AdminPort.getBotplay() ? 'ON' : 'OFF'), function() AdminPort.setBotplay(!AdminPort.getBotplay()));
		topButton(2, function() return 'PRACTICE: ' + (AdminPort.getPractice() ? 'ON' : 'OFF'), function() AdminPort.setPractice(!AdminPort.getPractice()));
		topButton(3, function() return 'BACK', function()
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			AdminPort.backToMenu();
		});

		diffText = new FlxText(0, 124, FlxG.width, '', 30);
		diffText.setFormat(null, 30, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		add(diffText);

		var hint = new FlxText(0, FlxG.height - 34, FlxG.width, 'Tap a song twice (or A / Enter) to play   -   Left/Right: difficulty   -   B / Esc: back', 18);
		hint.setFormat(null, 18, 0xFFAAAAAA, CENTER);
		add(hint);

		super.create();
		changeSelection(0);
		scroll = targetScroll();
		refreshTop();
	}

	function topButton(i:Int, label:Void->String, action:Void->Void)
	{
		var w = 280, gap = 16;
		var x = (FlxG.width - (w * 4 + gap * 3)) / 2 + i * (w + gap);
		var box = new FlxSprite(x, 62).makeGraphic(w, 50, 0xFF2A2A40);
		var t = new FlxText(x, 72, w, '', 26);
		t.setFormat(null, 26, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		add(box);
		add(t);
		topBoxes.push(box);
		topTexts.push(t);
		topLabels.push(label);
		topActions.push(action);
	}

	function refreshTop()
	{
		for (i in 0...topTexts.length)
			topTexts[i].text = topLabels[i]();
	}

	function difficulties():Array<String>
	{
		return songs.length > 0 ? AdminPort.difficulties(songs[cur]) : [''];
	}

	function changeSelection(by:Int)
	{
		if (songs.length == 0)
			return;
		cur = (cur + by + songs.length) % songs.length;
		lastCur = cur;
		var d = difficulties();
		if (diff >= d.length)
			diff = d.length - 1;
		changeDiff(0);
	}

	function changeDiff(by:Int)
	{
		var d = difficulties();
		diff = (diff + by + d.length) % d.length;
		diffText.text = d.length > 1 ? '< ' + d[diff].toUpperCase() + ' >' : d[diff].toUpperCase();
	}

	function targetScroll():Float
	{
		return cur * ROW_H - (FlxG.height - LIST_Y - 60) / 2 + ROW_H / 2;
	}

	function play()
	{
		if (songs.length == 0)
			return;
		FlxG.sound.play(Paths.sound('confirmMenu'));
		AdminPort.play(songs[cur], diff);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (controls.UI_UP_P)
			changeSelection(-1);
		if (controls.UI_DOWN_P)
			changeSelection(1);
		if (controls.UI_LEFT_P)
			changeDiff(-1);
		if (controls.UI_RIGHT_P)
			changeDiff(1);
		if (FlxG.mouse.wheel != 0)
			changeSelection(-FlxG.mouse.wheel);
		if (controls.ACCEPT)
			play();
		else if (controls.BACK #if android || FlxG.android.justReleased.BACK #end)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			AdminPort.backToMenu();
		}

		if (FlxG.mouse.justPressed)
		{
			var m = FlxG.mouse.getScreenPosition();
			var handled = false;
			for (i in 0...topBoxes.length)
			{
				var b = topBoxes[i];
				if (m.x >= b.x && m.x <= b.x + b.width && m.y >= b.y && m.y <= b.y + b.height)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'));
					topActions[i]();
					refreshTop();
					handled = true;
				}
			}
			if (!handled && m.y > 118 && m.y < LIST_Y - 10)
			{
				changeDiff(m.x < FlxG.width / 2 ? -1 : 1);
				handled = true;
			}
			if (!handled && m.y >= LIST_Y && m.y < FlxG.height - 40 && m.x > FlxG.width * 0.2 && m.x < FlxG.width * 0.8)
			{
				for (i in 0...rows.length)
				{
					var r = rows[i];
					if (m.y >= r.y - 6 && m.y < r.y + ROW_H - 6)
					{
						if (i == cur)
							play();
						else
						{
							FlxG.sound.play(Paths.sound('scrollMenu'));
							changeSelection(i - cur);
						}
						break;
					}
				}
			}
			m.put();
		}

		scroll += (targetScroll() - scroll) * Math.min(1, elapsed * 12);
		for (i in 0...rows.length)
		{
			var r = rows[i];
			r.y = LIST_Y + i * ROW_H - scroll;
			r.visible = r.y > LIST_Y - ROW_H && r.y < FlxG.height - 40;
			r.color = i == cur ? FlxColor.YELLOW : FlxColor.WHITE;
			r.alpha = i == cur ? 1 : 0.6;
		}
	}
}
