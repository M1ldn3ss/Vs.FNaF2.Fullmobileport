package;

import flixel.FlxG;
import openfl.utils.Assets as OpenFlAssets;
import WebFS.FileSystem;

using StringTools;

typedef AdminSong = {name:String, week:Int};

/**
 * What the admin panel needs from Vs FNaF 2: its songs (every week, hidden ones too),
 * difficulties, how to start a song, unlocks, botplay and practice.
 */
class AdminPort
{
	public static function songs():Array<AdminSong>
	{
		WeekData.reloadWeekFiles(null);
		var out:Array<AdminSong> = [];
		for (i in 0...WeekData.weeksList.length)
		{
			var week = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			for (s in week.songs)
				out.push({name: s[0], week: i});
		}
		return out;
	}

	static function chartExists(path:String):Bool
	{
		#if MODS_ALLOWED
		if (FileSystem.exists(Paths.modsJson(path)))
			return true;
		#end
		return OpenFlAssets.exists(Paths.json(path));
	}

	/** The week's difficulties that have a chart for this song (sets CoolUtil.difficulties to match). */
	static function available(song:AdminSong):Array<String>
	{
		PlayState.storyWeek = song.week;
		var week = WeekData.weeksLoaded.get(WeekData.weeksList[song.week]);
		WeekData.setDirectoryFromWeek(week);
		var all = CoolUtil.defaultDifficulties.copy();
		var diffStr:String = week != null ? week.difficulties : null;
		if (diffStr != null && diffStr.trim().length > 0)
			all = [for (d in diffStr.split(',')) if (d.trim().length > 0) d.trim()];
		CoolUtil.difficulties = all;
		var lower = Paths.formatToSongPath(song.name);
		var found:Array<String> = [];
		for (i in 0...all.length)
			if (chartExists(lower + '/' + Paths.formatToSongPath(Highscore.formatSong(lower, i))))
				found.push(all[i]);
		return found.length > 0 ? found : [all[0]];
	}

	public static function difficulties(song:AdminSong):Array<String>
		return available(song);

	public static function play(song:AdminSong, diffIndex:Int):Void
	{
		var found = available(song);
		CoolUtil.difficulties = found;
		var d = diffIndex < found.length ? diffIndex : 0;
		var lower = Paths.formatToSongPath(song.name);
		PlayState.SONG = Song.loadFromJson(Highscore.formatSong(lower, d), lower);
		PlayState.isStoryMode = false;
		PlayState.storyDifficulty = d;
		PlayState.storyWeek = song.week;
		if (FlxG.sound.music != null)
			FlxG.sound.music.volume = 0;
		LoadingState.loadAndSwitchState(new PlayState());
	}

	public static function unlockAll():Void
	{
		WeekData.reloadWeekFiles(null);
		for (w in WeekData.weeksList)
			StoryMenuState.weekCompleted.set(w, true);
		FlxG.save.data.weekCompleted = StoryMenuState.weekCompleted;
		FlxG.save.flush();
	}

	static function inSong():Bool
		return PlayState.instance != null && FlxG.state == PlayState.instance;

	public static function getBotplay():Bool
		return inSong() ? PlayState.instance.cpuControlled : ClientPrefs.getGameplaySetting('botplay', false);

	public static function setBotplay(on:Bool):Void
	{
		ClientPrefs.gameplaySettings.set('botplay', on);
		ClientPrefs.saveSettings();
		if (inSong())
		{
			PlayState.instance.cpuControlled = on;
			PlayState.instance.botplayTxt.visible = on;
		}
	}

	public static function getPractice():Bool
		return inSong() ? PlayState.instance.practiceMode : ClientPrefs.getGameplaySetting('practice', false);

	public static function setPractice(on:Bool):Void
	{
		ClientPrefs.gameplaySettings.set('practice', on);
		ClientPrefs.saveSettings();
		if (inSong())
			PlayState.instance.practiceMode = on;
	}

	public static function backToMenu():Void
		MusicBeatState.switchState(new MainMenuState());
}
