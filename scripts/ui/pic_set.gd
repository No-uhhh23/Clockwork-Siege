class_name KsPicSet
## A Preview.get_tex callback that sets a TextureRect's picture, holding the rect only weakly: a card closed before its picture
## is drawn no longer leaves a lambda that captured a freed node ("Lambda capture at index 0 was freed").
static func to(pic: Object) -> Callable:
	var w: WeakRef = weakref(pic)
	return func(t: Texture2D) -> void:
		var p: Object = w.get_ref()
		if p != null: p.set(&"texture", t)
