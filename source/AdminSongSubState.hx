package;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Small admin panel opened during a song (ADMIN button, or F7 on a keyboard).
 * The song is paused while it is open. The seek buttons jump ahead in the song.
 */
class AdminSongSubState extends FlxSubState
{
	var cam:FlxCamera;
	var boxes:Array<FlxSprite> = [];
	var buttons:Array<FlxText> = [];
	var actions:Array<Void->Void> = [];
	var labelFns:Array<Void->String> = [];
	var timeText:FlxText;

	static inline var PANEL_W = 560;
	static inline var ROW = 70;

	public function new()
	{
		super();
	}

	override function create()
	{
		super.create();

		cam = new FlxCamera();
		cam.bgColor = 0xB0000000;
		FlxG.cameras.add(cam, false);
		cameras = [cam];
		FlxG.mouse.visible = true;

		var px = (FlxG.width - PANEL_W) / 2;
		add(new FlxSprite(px, 20).makeGraphic(PANEL_W, 680, 0xF01C1C2C));

		var title = new FlxText(px, 30, PANEL_W, 'ADMIN', 40);
		title.setFormat(null, 40, FlxColor.YELLOW, CENTER, OUTLINE, FlxColor.BLACK);
		add(title);

		timeText = new FlxText(px, 80, PANEL_W, '', 24);
		timeText.setFormat(null, 24, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		add(timeText);

		var y = 124.0;
		row(y, [['RESUME', close]]);
		y += ROW;
		row(y, [['SKIP SONG', skipSong]]);
		y += ROW;
		row(y, [['+10s', seekBy.bind(10000)], ['+30s', seekBy.bind(30000)], ['+1 MIN', seekBy.bind(60000)]]);
		y += ROW;
		row(y, [['25%', seekTo.bind(0.25)], ['50%', seekTo.bind(0.5)], ['75%', seekTo.bind(0.75)], ['90%', seekTo.bind(0.9)]]);
		y += ROW;
		for (toggle in toggles())
		{
			row(y, [toggle]);
			y += ROW;
		}
		row(y, [['RESTART SONG', function()
		{
			close();
			FlxG.resetState();
		}]]);
		y += ROW;

		var hint = new FlxText(px, y, PANEL_W, 'Notes you skip past are gone until you restart', 18);
		hint.setFormat(null, 18, 0xFFAAAAAA, CENTER);
		add(hint);
		refresh();
	}

	// ---- what this game's admin can do ----

	function skipSong()
	{
		if (PlayState.instance != null)
			PlayState.instance.adminSkipRequested = true;
		close();
	}

	function toggles():Array<Array<Dynamic>>
	{
		return [
			[function() return 'BOTPLAY: ' + (AdminPort.getBotplay() ? 'ON' : 'OFF'), function() AdminPort.setBotplay(!AdminPort.getBotplay())],
			[function() return 'PRACTICE: ' + (AdminPort.getPractice() ? 'ON' : 'OFF'), function() AdminPort.setPractice(!AdminPort.getPractice())]
		];
	}

	function songLength():Float
	{
		return PlayState.instance != null ? PlayState.instance.adminSongLength() : 0;
	}

	function seek(time:Float)
	{
		if (PlayState.instance != null)
			PlayState.instance.adminSeek(time);
	}

	// ---- seeking ----

	function seekBy(ms:Float)
	{
		seek(Conductor.songPosition + ms);
	}

	function seekTo(part:Float)
	{
		seek(songLength() * part);
	}

	static function clock(ms:Float):String
	{
		var s = Std.int(Math.max(0, ms) / 1000);
		var sec = s % 60;
		return Std.int(s / 60) + ':' + (sec < 10 ? '0' : '') + sec;
	}

	// ---- buttons ----

	/** One row of buttons; each item is [label (String or Void->String), action]. */
	function row(y:Float, items:Array<Array<Dynamic>>)
	{
		var full = PANEL_W - 60;
		var gap = 10;
		var w = Std.int((full - gap * (items.length - 1)) / items.length);
		var x = (FlxG.width - full) / 2;
		for (item in items)
		{
			var label:Void->String;
			if (Std.isOfType(item[0], String))
			{
				var fixed:String = item[0];
				label = function() return fixed;
			}
			else
				label = item[0];
			var box = new FlxSprite(x, y).makeGraphic(w, 58, 0xFF2A2A40);
			var t = new FlxText(x, y + 12, w, '', 30);
			t.setFormat(null, 30, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			t.borderSize = 2;
			add(box);
			add(t);
			boxes.push(box);
			buttons.push(t);
			actions.push(item[1]);
			labelFns.push(label);
			x += w + gap;
		}
	}

	function refresh()
	{
		for (i in 0...buttons.length)
			buttons[i].text = labelFns[i]();
		if (timeText != null)
			timeText.text = clock(Conductor.songPosition) + ' / ' + clock(songLength());
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.F7)
		{
			close();
			return;
		}

		if (FlxG.mouse.justPressed)
		{
			var p = FlxG.mouse.getScreenPosition(cam);
			for (i in 0...boxes.length)
			{
				var b = boxes[i];
				if (p.x >= b.x && p.x <= b.x + b.width && p.y >= b.y && p.y <= b.y + b.height)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'));
					actions[i]();
					if (cam != null && cam.exists)
						refresh();
					break;
				}
			}
			p.put();
		}
	}

	override function close()
	{
		if (cam != null && FlxG.cameras.list.indexOf(cam) != -1)
			FlxG.cameras.remove(cam);
		cam = null;
		super.close();
	}
}
