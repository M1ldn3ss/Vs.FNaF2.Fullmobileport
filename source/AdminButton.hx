package;

import flixel.FlxG;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * Small ADMIN button in the top-left corner, shown once the admin code was entered.
 * Same as pressing F7: the in-song admin during a song, the admin song list anywhere else.
 * It sits on top of the game and keeps its taps to itself.
 */
class AdminButton extends Sprite
{
	static var instance:AdminButton;

	var label:TextField;
	var builtFor:Float = -1;
	var lastTap:Float = 0;

	public static function init():Void
	{
		if (instance != null)
			return;
		instance = new AdminButton();
		Lib.current.stage.addChild(instance);
	}

	function new()
	{
		super();
		visible = false;
		buttonMode = true;
		mouseChildren = false;
		label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.text = 'ADMIN';
		addChild(label);
		addEventListener(Event.ENTER_FRAME, onFrame);
		addEventListener(MouseEvent.MOUSE_DOWN, onPress);
		addEventListener(TouchEvent.TOUCH_BEGIN, onPress);
		addEventListener(MouseEvent.MOUSE_UP, stop);
		addEventListener(TouchEvent.TOUCH_END, stop);
		addEventListener(MouseEvent.CLICK, stop);
	}

	function build(h:Float)
	{
		builtFor = h;
		var bh = Math.max(28, h * 0.055);
		var bw = bh * 2.6;
		graphics.clear();
		graphics.beginFill(0x222222, 0.75);
		graphics.drawRoundRect(0, 0, bw, bh, bh * 0.4, bh * 0.4);
		graphics.endFill();
		graphics.lineStyle(2, 0xFFD54F, 0.9);
		graphics.drawRoundRect(0, 0, bw, bh, bh * 0.4, bh * 0.4);
		var f = new TextFormat('_sans', Std.int(bh * 0.5), 0xFFD54F, true);
		f.align = TextFormatAlign.CENTER;
		label.defaultTextFormat = f;
		label.text = 'ADMIN';
		label.width = bw;
		label.height = bh;
		label.y = (bh - bh * 0.62) / 2;
		x = bh * 0.25;
		y = bh * 0.25;
	}

	function onFrame(_)
	{
		var show = AdminUnlock.unlocked() && FlxG.state != null && !Std.isOfType(FlxG.state, AdminPanelState);
		if (show != visible)
			visible = show;
		if (!show)
			return;
		var h = Lib.current.stage.stageHeight;
		if (h != builtFor)
			build(h);
		// stay above the game (and anything added later)
		if (parent != null && parent.getChildIndex(this) < parent.numChildren - 1)
		{
			var top = parent.getChildAt(parent.numChildren - 1);
			if (Type.getClassName(Type.getClass(top)) != 'android.TouchKeyboard')
				parent.setChildIndex(this, parent.numChildren - 1);
		}
	}

	function onPress(e:Event)
	{
		e.stopImmediatePropagation();
		var now = haxe.Timer.stamp();
		if (now - lastTap < 0.4)
			return; // the same tap arrives as both touch and mouse
		lastTap = now;
		AdminUnlock.open();
	}

	function stop(e:Event)
	{
		e.stopImmediatePropagation();
	}
}
