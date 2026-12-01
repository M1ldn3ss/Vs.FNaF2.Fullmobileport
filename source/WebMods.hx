package;

#if html5
import flixel.FlxG;
import flixel.FlxState;
import haxe.io.Path;
import lime.app.Future;
import lime.app.Promise;
import lime.utils.AssetLibrary;
import lime.utils.AssetManifest;
import lime.utils.Assets as LimeAssets;
import openfl.utils.Assets;

using StringTools;

/**
 * Browser version: the mod's pictures (1.5 GB at full size) are not downloaded at the start.
 * They sit in the "modimg" library, which is registered without loading anything; the loading
 * screen before a song downloads only the pictures that song's stage, characters, events and
 * scripts name (see songImages). Menu pictures are in "modmenu", loaded with the game.
 */
class WebMods
{
	public static inline var LIB:String = 'modimg';

	/** Registers the "modimg" library (its file list only) so its pictures can be loaded one by one. */
	public static function init(done:Void->Void):Void
	{
		if (LimeAssets.getLibrary(LIB) != null)
		{
			done();
			return;
		}
		var path = LIB;
		var rootPath:String = null;
		@:privateAccess
		var libraryPaths = LimeAssets.libraryPaths;
		if (libraryPaths.exists(LIB))
		{
			path = libraryPaths[LIB];
			rootPath = Path.directory(path);
		}
		else
		{
			rootPath = Path.directory(path);
			@:privateAccess
			path = LimeAssets.__cacheBreak(path);
		}
		AssetManifest.loadFromFile(path, rootPath).onComplete(function(manifest)
		{
			var library = manifest != null ? AssetLibrary.fromManifest(manifest) : null;
			if (library != null)
			{
				@:privateAccess
				LimeAssets.libraries.set(LIB, library);
				library.onChange.add(LimeAssets.onChange.dispatch);
			}
			else
				trace('WebMods: could not read the picture list');
			done();
		}).onError(function(e)
		{
			trace('WebMods: picture list failed: $e');
			done();
		});
	}

	/** Frees the song pictures that the next song does not use (phones run out of memory otherwise). */
	public static function evictExcept(keep:Array<String>):Void
	{
		var cache = cast(Assets.cache, openfl.utils.AssetCache);
		var drop:Array<String> = [];
		@:privateAccess
		for (id in cache.bitmapData.keys())
			if (id.startsWith(LIB + ':') && keep.indexOf(id) == -1)
				drop.push(id);
		for (id in drop)
		{
			var bmp = Assets.cache.getBitmapData(id);
			Assets.cache.removeBitmapData(id);
			if (bmp != null)
				bmp.dispose();
		}
		if (drop.length > 0)
			trace('WebMods: freed ' + drop.length + ' pictures from the last song');
	}

	public static function isLoaded(id:String):Bool
		return Assets.cache.hasBitmapData(id);

	/** Starts downloading one picture; calls back when it is there (or failed). */
	public static function load(id:String, done:Void->Void):Void
	{
		if (isLoaded(id))
		{
			done();
			return;
		}
		Assets.loadBitmapData(id, true).onComplete(function(bmp)
		{
			toGpuOnly(bmp);
			done();
		}).onError(function(e)
		{
			trace('WebMods: could not load $id: $e');
			done();
		});
	}

	/**
	 * Keeps only the graphics-card copy of a picture (like Psych Engine 0.6's GPU caching):
	 * a browser otherwise holds every song picture twice, which made phones run out of memory
	 * and drop characters / stages.
	 */
	static function toGpuOnly(bmp:openfl.display.BitmapData):Void
	{
		if (bmp == null || FlxG.stage == null || FlxG.stage.context3D == null)
			return;
		try
		{
			bmp.lock();
			@:privateAccess
			if (bmp.__texture == null)
			{
				bmp.image.premultiplied = true;
				bmp.getTexture(FlxG.stage.context3D);
			}
			bmp.getSurface();
			bmp.disposeImage();
		}
		catch (e:Dynamic)
		{
			trace('WebMods: kept the normal copy ($e)');
		}
	}

	static var QUOTED = ~/["']([^"'\r\n]{1,160})["']/g;

	/** Asset ids ("modimg:mods/images/...png") of every picture the current song may use. */
	public static function songImages():Array<String>
	{
		var song = PlayState.SONG;
		if (song == null)
			return [];
		var texts:Array<String> = [];
		var readFiles = new Map<String, Bool>();
		function read(path:String)
		{
			if (readFiles.exists(path))
				return;
			readFiles.set(path, true);
			var t = WebFS.WebFiles.text(path);
			if (t != null)
				texts.push(t);
		}
		function readFolder(dir:String)
		{
			for (f in WebFS.WebFiles.children(dir))
				if (f.endsWith('.lua') || f.endsWith('.json') || f.endsWith('.txt'))
					read(dir + '/' + f);
		}

		var songPath = Paths.formatToSongPath(song.song);
		var stage = song.stage != null ? song.stage : 'stage';
		read('mods/stages/$stage.json');
		read('mods/stages/$stage.lua');
		readFolder('mods/data/$songPath');
		readFolder('mods/scripts');
		readFolder('mods/custom_events');
		readFolder('mods/custom_notetypes');
		for (c in [song.player1, song.player2, song.gfVersion])
			if (c != null)
				read('mods/characters/$c.json');

		var images = new Map<String, Bool>();
		var i = 0;
		while (i < texts.length) // texts grows when a character named in an event is found
		{
			var t = texts[i++];
			var pos = 0;
			while (QUOTED.matchSub(t, pos))
			{
				var token = QUOTED.matched(1).trim();
				var p = QUOTED.matchedPos();
				pos = p.pos + p.len;
				if (token.length == 0)
					continue;
				if (token.endsWith('.png'))
					token = token.substr(0, token.length - 4);
				if (token.startsWith('images/'))
					token = token.substr(7);
				var png = 'mods/images/$token.png';
				if (WebFS.WebFiles.isFile(png))
					images.set('$LIB:$png', true);
				var charJson = 'mods/characters/$token.json';
				if (WebFS.WebFiles.isFile(charJson))
					read(charJson);
			}
		}
		return [for (id in images.keys()) id];
	}

	public static function songImagesLoaded():Bool
	{
		for (id in songImages())
			if (!isLoaded(id))
				return false;
		return true;
	}
}

/** First screen in browsers: registers the mod's picture library, then the title screen. */
class WebBootState extends FlxState
{
	override function create()
	{
		super.create();
		WebMods.init(function() FlxG.switchState(new TitleState()));
	}
}
#end
