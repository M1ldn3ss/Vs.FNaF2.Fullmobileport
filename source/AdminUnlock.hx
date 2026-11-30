package;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.Lib;
import openfl.events.KeyboardEvent;

/**
 * The admin panel stays hidden until the code is typed anywhere in the game
 * (keyboard, or the swipe-in keyboard on phones). Once unlocked it stays unlocked (saved).
 * Then the ADMIN button (top-left) or F7 opens it: during a song the in-song admin,
 * anywhere else the admin song list.
 */
class AdminUnlock
{
	public static inline var CODE:String = '3203857613';

	static var typed:String = '';
	static var listening:Bool = false;

	public static function unlocked():Bool
	{
		return FlxG.save.data != null && FlxG.save.data.adminUnlocked == true;
	}

	/** Starts listening for the code and F7 (call once at startup). */
	public static function init():Void
	{
		if (listening)
			return;
		listening = true;
		Lib.current.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKey);
		AdminButton.init();
	}

	static function onKey(e:KeyboardEvent):Void
	{
		var c = e.keyCode;
		if (c == 118) // F7
		{
			open();
			return;
		}
		var digit:Int = -1;
		if (c >= 48 && c <= 57)
			digit = c - 48; // number row
		else if (c >= 96 && c <= 105)
			digit = c - 96; // number pad
		if (digit < 0)
			return;
		typed = (typed + digit).substr(-CODE.length);
		if (typed == CODE)
		{
			typed = '';
			unlock();
		}
	}

	/** ADMIN button / F7: in-song admin during a song, the admin song list anywhere else. */
	public static function open():Void
	{
		if (!unlocked())
			return;
		var st = FlxG.state;
		if (st == null)
			return;
		if (Std.isOfType(st, PlayState))
		{
			if (PlayState.instance != null)
				PlayState.instance.adminOpenRequested = true;
			return;
		}
		var name = Type.getClassName(Type.getClass(st));
		if (Std.isOfType(st, AdminPanelState) || Std.isOfType(st, LoadingState) || name.indexOf('editors.') == 0)
			return;
		if (st.subState != null && !Std.isOfType(st.subState, CustomFadeTransition))
			return; // a menu popup is open
		FlxG.sound.play(Paths.sound('scrollMenu'));
		FlxG.switchState(new AdminPanelState());
	}

	public static function unlock():Void
	{
		if (unlocked())
			return;
		FlxG.save.data.adminUnlocked = true;
		FlxG.save.flush();
		FlxG.sound.play(Paths.sound('confirmMenu'));
		flashMessage('ADMIN PANEL UNLOCKED\nTap ADMIN (top left) or press F7');
	}

	/** Shows a short message on top of whatever is on screen. */
	public static function flashMessage(msg:String):Void
	{
		var state = FlxG.state;
		if (state == null)
			return;
		var cam = new FlxCamera();
		cam.bgColor.alpha = 0;
		FlxG.cameras.add(cam, false);
		var txt = new FlxText(0, FlxG.height * 0.4, FlxG.width, msg, 40);
		txt.setFormat(null, 40, FlxColor.YELLOW, CENTER, OUTLINE, FlxColor.BLACK);
		txt.borderSize = 3;
		txt.scrollFactor.set();
		txt.cameras = [cam];
		state.add(txt);
		FlxTween.tween(txt, {alpha: 0}, 0.6, {
			startDelay: 2.2,
			onComplete: function(_)
			{
				state.remove(txt, true);
				txt.destroy();
				if (FlxG.cameras.list.indexOf(cam) != -1)
					FlxG.cameras.remove(cam);
			}
		});
	}
}
