package;

import Conductor.BPMChangeEvent;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.FlxBasic;
import flixel.FlxSprite;

class MusicBeatSubstate extends FlxSubState
{
	public function new()
	{
		super();
	}


	#if (mobile || html5)
	/** On-screen arrows + A/B (touches press real keys, see android/TouchKeys). */
	var touchPad:android.flixel.FlxVirtualPad;
	var touchPadChecked:Bool = false;

	function autoTouchPad()
	{
		if (touchPadChecked)
			return;
		touchPadChecked = true;
		if (Std.isOfType(this, CustomFadeTransition))
			return; // screen fades are not menus
		touchPad = android.MobilePad.create(this, android.flixel.FlxVirtualPad.FlxDPadMode.LEFT_FULL,
			android.flixel.FlxVirtualPad.FlxActionMode.A_B);
	}

	override function destroy()
	{
		if (touchPad != null && touchPad.padCamera != null && FlxG.cameras.list.indexOf(touchPad.padCamera) != -1)
			FlxG.cameras.remove(touchPad.padCamera);
		super.destroy();
	}
	#end

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;
	private var controls(get, never):Controls;

	inline function get_controls():Controls
		return PlayerSettings.player1.controls;

	override function update(elapsed:Float)
	{
		#if (mobile || html5)
		autoTouchPad();
		#end
		//everyStep();
		var oldStep:Int = curStep;

		updateCurStep();
		curBeat = Math.floor(curStep / 4);

		if (oldStep != curStep && curStep > 0)
			stepHit();


		super.update(elapsed);
	}

	private function updateCurStep():Void
	{
		var lastChange:BPMChangeEvent = {
			stepTime: 0,
			songTime: 0,
			bpm: 0
		}
		for (i in 0...Conductor.bpmChangeMap.length)
		{
			if (Conductor.songPosition > Conductor.bpmChangeMap[i].songTime)
				lastChange = Conductor.bpmChangeMap[i];
		}

		curStep = lastChange.stepTime + Math.floor((Conductor.songPosition - lastChange.songTime) / Conductor.stepCrochet);
	}

	public function stepHit():Void
	{
		if (curStep % 4 == 0)
			beatHit();
	}

	public function beatHit():Void
	{
		//do literally nothing dumbass
	}
}
