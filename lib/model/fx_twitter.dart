// ignore_for_file: unnecessary_type_name_in_constructor

class const FxTweetAuthor({
  required final String name,
  required final String screenName,
  required final String avatarUrl,
  final bool verified = false,
}) {
  factory FxTweetAuthor.fromJson(Map<String, dynamic> json) {
    return FxTweetAuthor(
      name: json['name'] as String? ?? '',
      screenName: json['screen_name'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      verified:
          (json['verification'] as Map<String, dynamic>?)?['verified'] == true,
    );
  }
}

class const FxTweetMediaFormat({
  required final String url,
  final int? bitrate,
  final String? container,
  final String? codec,
  final String? contentType,
}) {
  factory FxTweetMediaFormat.fromJson(Map<String, dynamic> json) {
    return FxTweetMediaFormat(
      url: json['url'] as String? ?? '',
      bitrate: (json['bitrate'] as num?)?.toInt(),
      container: json['container'] as String?,
      codec: json['codec'] as String?,
      contentType: json['content_type'] as String?,
    );
  }
}

class const FxTweetMedia({
  required final String type,
  required final String url,
  final String? id,
  final String? thumbnailUrl,
  final int? width,
  final int? height,
  final String? altText,
  final List<FxTweetMediaFormat> formats = const [],
  final List<FxTweetMediaFormat> variants = const [],
}) {
  factory FxTweetMedia.fromJson(Map<String, dynamic> json) {
    List<FxTweetMediaFormat> parseFormats(String key) {
      return (json[key] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FxTweetMediaFormat.fromJson)
          .toList();
    }

    return FxTweetMedia(
      type: json['type'] as String? ?? 'photo',
      url: json['url'] as String? ?? '',
      id: json['id'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
      altText: json['altText'] as String?,
      formats: parseFormats('formats'),
      variants: parseFormats('variants'),
    );
  }

  bool get isVideo => type == 'video' || type == 'gif';
}

class const FxCommunityNoteEntityRef({
  required final String type,
  required final String url,
  required final String urlType,
}) {
  factory FxCommunityNoteEntityRef.fromJson(Map<String, dynamic> json) {
    return FxCommunityNoteEntityRef(
      type: json['type'] as String? ?? '',
      url: json['url'] as String? ?? '',
      urlType: json['urlType'] as String? ?? '',
    );
  }
}

class const FxCommunityNoteEntity({
  required final int fromIndex,
  required final int toIndex,
  required final FxCommunityNoteEntityRef ref,
}) {
  factory FxCommunityNoteEntity.fromJson(Map<String, dynamic> json) {
    return FxCommunityNoteEntity(
      fromIndex: (json['fromIndex'] as num?)?.toInt() ?? 0,
      toIndex: (json['toIndex'] as num?)?.toInt() ?? 0,
      ref: FxCommunityNoteEntityRef.fromJson(
        json['ref'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class const FxCommunityNote({
  required final String text,
  final List<FxCommunityNoteEntity> entities = const [],
}) {
  factory FxCommunityNote.fromJson(Map<String, dynamic> json) {
    return FxCommunityNote(
      text: json['text'] as String? ?? '',
      entities: (json['entities'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FxCommunityNoteEntity.fromJson)
          .toList(),
    );
  }
}

class const FxTweetTextFacet({
  required final String type,
  required final int start,
  required final int end,
  final String? display,
  final String? original,
  final String? replacement,
  final String? screenName,
  final String? text,
}) {
  factory FxTweetTextFacet.fromJson(Map<String, dynamic> json) {
    final indices = json['indices'] as List<dynamic>? ?? const [];
    return FxTweetTextFacet(
      type: json['type'] as String? ?? '',
      start: indices.isNotEmpty ? (indices[0] as num).toInt() : 0,
      end: indices.length > 1 ? (indices[1] as num).toInt() : 0,
      display: json['display'] as String?,
      original: json['original'] as String?,
      replacement: json['replacement'] as String?,
      screenName: json['screen_name'] as String?,
      text: json['text'] as String?,
    );
  }
}

class const FxTweetRawText({
  required final String text,
  final int displayStart = 0,
  final int? displayEnd,
  final List<FxTweetTextFacet> facets = const [],
}) {
  factory FxTweetRawText.fromJson(Map<String, dynamic> json) {
    final range = json['display_text_range'] as List<dynamic>? ?? const [];
    return FxTweetRawText(
      text: json['text'] as String? ?? '',
      displayStart: range.isNotEmpty ? (range[0] as num).toInt() : 0,
      displayEnd: range.length > 1 ? (range[1] as num).toInt() : null,
      facets: (json['facets'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FxTweetTextFacet.fromJson)
          .toList(),
    );
  }
}

class FxTweetMediaSet {
  final List<FxTweetMedia> all;

  const FxTweetMediaSet({this.all = const []});

  factory FxTweetMediaSet.fromJson(Map<String, dynamic> json) {
    List<FxTweetMedia> parseMediaList(String key) {
      return (json[key] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FxTweetMedia.fromJson)
          .toList();
    }

    final all = parseMediaList('all');
    return FxTweetMediaSet(
      all: all.isNotEmpty
          ? all
          : [...parseMediaList('photos'), ...parseMediaList('videos')],
    );
  }
}

class const FxTweet({
  required final String text,
  required final FxTweetAuthor author,
  required final DateTime? createdAt,
  required final String lang,
  required final String url,
  final FxTweetRawText? rawText,
  final FxTweetMediaSet media = const FxTweetMediaSet(),
  final String? source,
  final bool possiblySensitive = false,
  final bool isNoteTweet = false,
  final FxCommunityNote? communityNote,
  final String? replyingTo,
  final String? replyingToStatus,
  final String? id,
  final int? replies,
  final int? retweets,
  final int? likes,
  final int? bookmarks,
  final int? views,
  final int? quotes,
  final FxTweet? quote,
}) {
  factory FxTweet.fromJson(Map<String, dynamic> json) {
    int? optionalInt(String key) => (json[key] as num?)?.toInt();
    final timestamp = optionalInt('created_timestamp');
    return FxTweet(
      text: json['text'] as String? ?? '',
      rawText: json['raw_text'] is Map<String, dynamic>
          ? FxTweetRawText.fromJson(json['raw_text'] as Map<String, dynamic>)
          : null,
      author: FxTweetAuthor.fromJson(
        json['author'] as Map<String, dynamic>? ?? const {},
      ),
      createdAt: timestamp != null
          ? DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true)
          : DateTime.tryParse(json['created_at'] as String? ?? ''),
      media: json['media'] is Map<String, dynamic>
          ? FxTweetMediaSet.fromJson(json['media'] as Map<String, dynamic>)
          : const FxTweetMediaSet(),
      lang: json['lang'] as String? ?? '',
      url: json['url'] as String? ?? '',
      source: json['source'] as String?,
      possiblySensitive: json['possibly_sensitive'] == true,
      isNoteTweet: json['is_note_tweet'] == true,
      communityNote: json['community_note'] is Map<String, dynamic>
          ? FxCommunityNote.fromJson(
              json['community_note'] as Map<String, dynamic>,
            )
          : null,
      replyingTo: json['replying_to'] as String?,
      replyingToStatus: json['replying_to_status'] as String?,
      id: json['id_str'] as String? ?? json['id'] as String?,
      replies: optionalInt('replies'),
      retweets: optionalInt('retweets'),
      likes: optionalInt('likes'),
      bookmarks: optionalInt('bookmarks'),
      views: optionalInt('views'),
      quotes: optionalInt('quotes'),
      quote: json['quote'] is Map<String, dynamic>
          ? FxTweet.fromJson(json['quote'] as Map<String, dynamic>)
          : null,
    );
  }
}
