// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get errorLog => 'Error log';

  @override
  String get errorLogHint =>
      'The last 100 errors stay on this device. Logs exclude accounts, request content and full links. Nothing is uploaded automatically.';

  @override
  String get recordErrors => 'Record errors';

  @override
  String get emptyErrors => 'No errors recorded';

  @override
  String get clearErrorsQuestion => 'Clear the error log on this device?';

  @override
  String get playerControlsPreview => 'Playback controls preview';

  @override
  String get mpvParameters => 'MPV parameters';

  @override
  String get mpvParametersHelp =>
      'Changes apply the next time the player opens media. Larger buffers use more memory.';

  @override
  String get mpvVodBuffer => 'MPV video buffer';

  @override
  String get mpvLiveBuffer => 'MPV live buffer';

  @override
  String get mpvNetworkTimeout => 'MPV network timeout';

  @override
  String get hideSensitivePosts => 'Hide sensitive posts until confirmed';

  @override
  String get liveSessionExpired => 'Sign in to otoo.live again on this device.';

  @override
  String get liveUidMismatch => 'The live account has a different UID. Sign in separately.';

  @override
  String get sessionNotSaved => 'Signed in, but secure storage could not be updated.';

  @override
  String get invalidLogin => 'Check your account and password.';

  @override
  String get serviceUnavailable => 'Service unavailable. Try again later.';

  @override
  String get missingAccountDetails => 'Account details are incomplete. Try again later.';

  @override
  String get liveExpired => 'Your live session expired. Sign in to otoo.live again.';

  @override
  String get secureStorageUnavailable => 'Can\'t access secure storage.';

  @override
  String get draft => 'Draft';

  @override
  String get sourceNotDownloadable => 'This source has no downloadable video.';

  @override
  String get lengthUnavailable => 'Can\'t check video length. Switch sources.';

  @override
  String get invalidSegment => 'Invalid video segment. Try again or switch sources.';

  @override
  String get noDownloadSource => 'No direct download available.';

  @override
  String get emptyVideo => 'No video data received. Try again.';

  @override
  String get expiredVideoLink => 'Video link expired. Try again.';

  @override
  String get offsetMismatch => 'Segment position is incorrect. Switch sources.';

  @override
  String get videoChanged => 'Video changed. Start a new download.';

  @override
  String get downloadIncomplete => 'Download incomplete. Try again.';

  @override
  String get invalidHeader => 'Invalid file header';

  @override
  String get fileSizeMismatch => 'File size differs from the server.';

  @override
  String get officialChannel => 'Official channel';

  @override
  String get media => 'Media';

  @override
  String get defaultSource => 'Default';

  @override
  String get overseasSource => 'Overseas';

  @override
  String get audioOnly => 'Audio only';

  @override
  String get listenToVideo => 'Listen to video';

  @override
  String get listenUsingVideo => 'Still using the video stream';

  @override
  String get backupSource => 'Backup';

  @override
  String get noImageUrl => 'The host didn\'t return a valid HTTPS image link.';

  @override
  String get none => 'None';

  @override
  String get following => 'Following';

  @override
  String get followers => 'Followers';

  @override
  String get likesReceived => 'Likes';

  @override
  String get play => 'Play';

  @override
  String get liveRoom => 'Live room';

  @override
  String get liveChat => 'Live chat';

  @override
  String get liveChatHint => 'Message this room…';

  @override
  String get liveChatUnavailable => 'Couldn’t refresh live chat';

  @override
  String get liveChatDisabled => 'Chat is disabled in this room';

  @override
  String get liveChatSignIn => 'Sign in to otoo.live to chat';

  @override
  String get liveChatCooldown => 'Please wait before sending again';

  @override
  String get systemPip => 'Picture-in-picture';

  @override
  String get exitPip => 'Exit picture-in-picture';

  @override
  String get resizePip => 'Resize picture-in-picture';

  @override
  String get desktopAudioHelp =>
      'Keep listening when minimized. Pause or stop with system media controls.';

  @override
  String get desktopPipFailed => 'Couldn’t resize the player window. Try again.';

  @override
  String get systemPipFailed => 'Can’t open picture-in-picture. Check Android permissions.';

  @override
  String get autoPip => 'Picture-in-picture on Home';

  @override
  String get autoPipHelp => 'Keep watching when you go Home from a playing video or live stream';

  @override
  String get backgroundAudio => 'Background audio';

  @override
  String get backgroundAudioHelp =>
      'Keep videos and live streams playing in other apps or on the lock screen. Audio-only mode works in the background automatically. Use system media controls to pause or stop.';

  @override
  String get backgroundAudioFailed =>
      'Background audio is unavailable. Playback will pause when you leave the app.';

  @override
  String get notifications => 'System';

  @override
  String get siteChat => 'Site chat';

  @override
  String get moderationLog => 'Moderation';

  @override
  String get staffInvites => 'Cast invites';

  @override
  String get noModerationLogs => 'No moderation records';

  @override
  String get noStaffInvites => 'No cast invitations';

  @override
  String get auditReported => 'Reported';

  @override
  String get auditAppealed => 'Appealed';

  @override
  String get auditAvatar => 'Avatar';

  @override
  String get loginExpired => 'Sign in again from your profile.';

  @override
  String get forbidden => 'This account doesn\'t have access.';

  @override
  String get contentUnavailable => 'Content removed or unavailable.';

  @override
  String get tooManyRequests => 'Too many requests. Try again later.';

  @override
  String get requestTimedOut => 'Connection timed out. Check your network and retry.';

  @override
  String get noConnection => 'Can\'t connect. Check your network.';

  @override
  String get invalidResponse => 'Can\'t read this content.';

  @override
  String get loadFailed => 'Couldn\'t load. Try again later.';

  @override
  String get skippedDownload => 'Skipped a damaged download record.';

  @override
  String get offlineFolderUnavailable => 'Can\'t access the download folder.';

  @override
  String get skippedPartial => 'Skipped an invalid partial download.';

  @override
  String get segmentUnavailable => 'Can\'t access downloaded segments.';

  @override
  String get resumeUnavailable => 'Can\'t restore unfinished downloads.';

  @override
  String get indexNotSaved => 'Couldn\'t save the download index.';

  @override
  String get temporaryFilesFailed => 'Can\'t clear temporary files. Check storage permissions.';

  @override
  String get resumeCleanupFailed => 'Couldn\'t remove completed download records.';

  @override
  String get offlineSaveFailed => 'Couldn\'t save the record. Check storage and retry.';

  @override
  String get offlineWriteFailed => 'Can\'t write the file. Check free space and permissions.';

  @override
  String get downloadTimedOut => 'Download timed out. Check your network and retry.';

  @override
  String get downloadInterrupted => 'Download interrupted. Check your network and retry.';

  @override
  String get invalidDownload => 'Invalid video or account details.';

  @override
  String get selectVideoFirst => 'Select a video to upload.';

  @override
  String get chooseValidDuration => 'Choose a video between 1 second and 8 hours long.';

  @override
  String get selectCoverFirst => 'Choose a video cover.';

  @override
  String get chooseCopyright => 'Select a copyright type.';

  @override
  String get damagedFile => 'File is empty or damaged.';

  @override
  String get invalidImage => 'Select a valid JPG, PNG, GIF or WebP image.';

  @override
  String get invalidVideo => 'Select an MP4, MOV or M4V video.';

  @override
  String get durationLimit => 'Videos must be between 1 second and 8 hours long.';

  @override
  String get unknownDuration => 'Can\'t read the video duration. Check the file.';

  @override
  String get invalidUploadUrl => 'Invalid upload link. Try again.';

  @override
  String get uploadCancelled => 'Upload canceled.';

  @override
  String get accountChanged => 'Account switched.';

  @override
  String get fileChanged => 'File changed. Select it again.';

  @override
  String get missingChunkReceipt => 'No segment confirmation. Try again.';

  @override
  String get uploadInterrupted => 'Upload interrupted. Check your network and retry.';

  @override
  String get live => 'Live';

  @override
  String get recommended => 'For you';

  @override
  String get popular => 'Popular';

  @override
  String get latest => 'Latest';

  @override
  String get sections => 'Categories';

  @override
  String get allPosts => 'Everyone';

  @override
  String get illustrations => 'Art';

  @override
  String get channels => 'Channels';

  @override
  String get mediaLibrary => 'Media library';

  @override
  String get chatRoom => 'Chat';

  @override
  String get videos => 'Videos';

  @override
  String get posts => 'Posts';

  @override
  String get users => 'People';

  @override
  String get channelItems => 'Channel posts';

  @override
  String get uploads => 'Uploads';

  @override
  String get relatedVideos => 'Related videos';

  @override
  String get comments => 'Comments';

  @override
  String get favorites => 'Favorites';

  @override
  String get cloudHistory => 'Cloud history';

  @override
  String get inbox => 'Messages';

  @override
  String get replies => 'Replies';

  @override
  String get mentions => 'Mentions';

  @override
  String get manageVideos => 'Videos';

  @override
  String get managePosts => 'Posts';

  @override
  String get manageArt => 'Art';

  @override
  String get manageMedia => 'Media';

  @override
  String get myChannels => 'My channels';

  @override
  String get imagePlaceholder => '[Image]';

  @override
  String get unlike => 'Unlike';

  @override
  String get like => 'Like';

  @override
  String get removeFavorite => 'Unfavorite';

  @override
  String get favorite => 'Favorite';

  @override
  String get share => 'Share';

  @override
  String get back => 'Back';

  @override
  String get backHome => 'Go home';

  @override
  String get sendBullet => 'Send danmaku';

  @override
  String get hideBullets => 'Hide danmaku';

  @override
  String get enableBullets => 'Enable danmaku';

  @override
  String get bulletSettings => 'Danmaku settings';

  @override
  String get playbackOptions => 'Playback options';

  @override
  String get playAgain => 'Play again';

  @override
  String get resume => 'Resume';

  @override
  String get pause => 'Pause';

  @override
  String get replay => 'Replay';

  @override
  String get liveNow => 'Live now';

  @override
  String get unmute => 'Unmute';

  @override
  String get mute => 'Mute';

  @override
  String get aspectRatio => 'Aspect ratio';

  @override
  String get playbackSpeed => 'Speed';

  @override
  String get playbackSource => 'Source';

  @override
  String get exitFullscreen => 'Exit fullscreen';

  @override
  String get fullscreen => 'Fullscreen';

  @override
  String get directionPad => 'D-pad';

  @override
  String get select => 'Select';

  @override
  String get ok => 'OK';

  @override
  String get activate => 'Activate';

  @override
  String get backToVideo => 'Back to video';

  @override
  String get selectControls => 'Controls';

  @override
  String get unplayable => 'Can\'t play this media.';

  @override
  String get mediaFailed => 'Couldn\'t load media.';

  @override
  String get notLive => 'Offline';

  @override
  String get removeSaved => 'Remove from Watch later';

  @override
  String get saveForLater => 'Watch later';

  @override
  String get otherStreams => 'More live streams';

  @override
  String get started => 'Started';

  @override
  String get lastStream => 'Last live';

  @override
  String get closeMini => 'Close mini player';

  @override
  String get restorePlayer => 'Return to video';

  @override
  String get closePanel => 'Close panel';

  @override
  String get showBullets => 'Show danmaku';

  @override
  String get bulletArea => 'Display area';

  @override
  String get opacity => 'Opacity';

  @override
  String get bulletSize => 'Text size';

  @override
  String get moreSettings => 'More settings';

  @override
  String get playerVolume => 'Player volume';

  @override
  String get fitInside => 'Fit';

  @override
  String get cropFill => 'Crop to fill';

  @override
  String get stretch => 'Stretch';

  @override
  String get reload => 'Reload';

  @override
  String get downloads => 'Downloads';

  @override
  String get streamOffline => 'This creator is offline.';

  @override
  String get noSource => 'No sources available.';

  @override
  String get bulletsUnavailable => 'Danmaku unavailable.';

  @override
  String get playerTimeout => 'Player startup timed out.';

  @override
  String get playerFailed => 'Couldn\'t start playback.';

  @override
  String get localFailed => 'Can\'t play the download. Try streaming.';

  @override
  String get playbackFailed => 'Playback failed. Retry or switch sources.';

  @override
  String get liveInterrupted => 'Stream interrupted.';

  @override
  String get videoInterrupted => 'Playback interrupted.';

  @override
  String get stalled => 'Playback stalled. Retry or switch sources.';

  @override
  String get videoRetry => 'Playback interrupted. Try again.';

  @override
  String get progressLocal => 'Progress saved locally. Cloud sync failed.';

  @override
  String get toggleFailed => 'Couldn\'t change playback state.';

  @override
  String get rateUnsupported => 'This device doesn\'t support that speed.';

  @override
  String get volumeFailed => 'Can\'t change volume.';

  @override
  String get seekFailed => 'Can\'t seek to this position.';

  @override
  String get captureUnavailable => 'Can\'t capture this frame.';

  @override
  String get captureSaved => 'Screenshot saved';

  @override
  String get captureFailed => 'Couldn\'t save screenshot. Try again.';

  @override
  String get fastForward => 'Forward';

  @override
  String get rewind => 'Rewind';

  @override
  String get unlock => 'Unlock';

  @override
  String get lock => 'Lock';

  @override
  String get screenshot => 'Screenshot';

  @override
  String get fragmentUnavailable => 'Can\'t read this segment.';

  @override
  String get useVolumeKeys => 'Use the volume buttons on your device.';

  @override
  String get mediaVolume => 'Media volume';

  @override
  String get volume => 'Volume';

  @override
  String get description => 'Description';

  @override
  String get related => 'Related';

  @override
  String get bulletHint => 'Send danmaku…';

  @override
  String get liked => 'Liked';

  @override
  String get favorited => 'Saved';

  @override
  String get added => 'Added';

  @override
  String get watchLater => 'Watch later';

  @override
  String get about => 'About Sekiya';

  @override
  String get aboutSummary => 'Third-party client for OTTOhub and otoo.live';

  @override
  String get appVersion => 'App version';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get autoCheckUpdates => 'Check automatically';

  @override
  String get autoCheckUpdatesHelp =>
      'Check GitHub for stable releases on startup, at most once a day. Paused in private mode. Ask before downloading.';

  @override
  String get checkingUpdates => 'Checking for updates…';

  @override
  String get noUpdates => 'No newer stable release available';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get downloadUpdate => 'Download update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateCheckFailed =>
      'Could not check for updates. Check your connection or visit the releases page.';

  @override
  String get updateDownloadFailed =>
      'Download incomplete. Check your connection and free space, then try again.';

  @override
  String get updateVerifying => 'Verifying package…';

  @override
  String get updateInvalid =>
      'Verification failed. Installation blocked. Download again or check the releases page.';

  @override
  String get updateReady =>
      'Package verified. Save any work before continuing. Android will ask for confirmation.';

  @override
  String get updateInstall => 'Install update';

  @override
  String get updatePermission => 'Allow installs from Sekiya, then return and tap Install update.';

  @override
  String get updateOpenSettings => 'Open settings';

  @override
  String get updateInstallFailed =>
      'Could not open the installer or settings. Copy the release link to update manually.';

  @override
  String get copyReleasePage => 'Copy release link';

  @override
  String get updateCheckingPrivacy =>
      'Updates connect to GitHub without sending account information. Turn off automatic checks in About Sekiya. Packages are downloaded to the app cache only on request.';

  @override
  String get tvEdition => 'TV';

  @override
  String get standardEdition => 'Standard';

  @override
  String get versionCopied => 'Version copied';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get contentSensitive => 'This content contains sensitive images.';

  @override
  String get viewAnyway => 'View anyway';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get sensitiveHidden => 'Sensitive content hidden';

  @override
  String get playLinkedVideo => 'Play linked video';

  @override
  String get postLoadRetry => 'Couldn\'t load the full post. Retry';

  @override
  String get copyBody => 'Copy text';

  @override
  String get bodyCopied => 'Text copied';

  @override
  String get postDetails => 'Post details';

  @override
  String get mediaDetails => 'Media details';

  @override
  String get copyMediaLink => 'Copy media link';

  @override
  String get mediaCopied => 'Media link copied';

  @override
  String get enterRoom => 'Join stream';

  @override
  String get open => 'Open';

  @override
  String get addToWatchLater => 'Add to Watch later';

  @override
  String get copyTitle => 'Copy title';

  @override
  String get titleCopied => 'Title copied';

  @override
  String get blockVideo => 'Block this video';

  @override
  String get blockCreator => 'Block videos by this creator';

  @override
  String get blockKeyword => 'Block a title keyword';

  @override
  String get moreActions => 'More actions';

  @override
  String get customColor => 'Custom theme color';

  @override
  String get fallbackColor => 'Fallback ';

  @override
  String get colorValue => 'Hex color';

  @override
  String get invalidHex => 'Enter six hexadecimal digits.';

  @override
  String get hue => 'Hue';

  @override
  String get saturation => 'Saturation';

  @override
  String get brightness => 'Brightness';

  @override
  String get colorPreview => 'Theme preview';

  @override
  String get cancel => 'Cancel';

  @override
  String get apply => 'Apply';

  @override
  String get allComments => 'All comments';

  @override
  String get allReplies => 'All replies';

  @override
  String get commentDetails => 'Comment details';

  @override
  String get oldestFirst => 'Oldest first';

  @override
  String get newestFirst => 'Newest first';

  @override
  String get writeComment => 'Comment';

  @override
  String get pinned => 'Pinned';

  @override
  String get author => 'Author';

  @override
  String get me => 'Me';

  @override
  String get expandReplies => 'Show replies  ›';

  @override
  String get reply => 'Reply';

  @override
  String get copyComment => 'Copy comment';

  @override
  String get commentCopied => 'Comment copied';

  @override
  String get commentSent => 'Comment posted';

  @override
  String get replySent => 'Reply posted';

  @override
  String get white => 'White';

  @override
  String get coral => 'Coral';

  @override
  String get gold => 'Gold';

  @override
  String get mint => 'Mint';

  @override
  String get skyBlue => 'Sky blue';

  @override
  String get lilac => 'Lilac';

  @override
  String get pink => 'Pink';

  @override
  String get accountSwitched => 'Account changed. Reopen the composer.';

  @override
  String get videoSwitched => 'Video changed. Reopen the composer.';

  @override
  String get scrolling => 'Scroll';

  @override
  String get top => 'Top';

  @override
  String get bottom => 'Bottom';

  @override
  String get close => 'Close';

  @override
  String get bulletPrompt => 'What\'s on your mind right now?';

  @override
  String get commentPrompt => 'Write a comment…';

  @override
  String get replyPrompt => 'Write a reply…';

  @override
  String get retry => 'Retry';

  @override
  String get send => 'Send';

  @override
  String get memberProfile => 'Profile';

  @override
  String get conversationUnavailable => 'Conversation unavailable.';

  @override
  String get recallQuestion => 'Unsend this message?';

  @override
  String get confirmRecall => 'Unsend';

  @override
  String get recallNotice => 'This removes the message from the conversation for both people.';

  @override
  String get messageRecalled => 'Message unsent';

  @override
  String get firstMessage => 'Send a message to start chatting.';

  @override
  String get earlierMessages => 'Earlier messages';

  @override
  String get latestMessage => 'Jump to latest';

  @override
  String newChatMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# new messages',
      one: '# new message',
    );
    return '$_temp0';
  }

  @override
  String get cancelQuote => 'Cancel quote';

  @override
  String get messageHint => 'Write a message…';

  @override
  String get sendMessage => 'Send message';

  @override
  String get cover => 'Cover';

  @override
  String get fileReadFailed => 'Can\'t read the file. Select it again.';

  @override
  String get uploadCover => 'Upload cover';

  @override
  String get uploadVideo => 'Upload video';

  @override
  String get titleRequired => 'Enter a title.';

  @override
  String get tagLimit => 'Add up to 10 tags.';

  @override
  String get tagRequired => 'Add at least one tag.';

  @override
  String get postRequired => 'Write your post.';

  @override
  String get videoIdRequired => 'Enter a valid OV video ID.';

  @override
  String get saveToCloudQuestion => 'Save to the cloud?';

  @override
  String get confirmSubmit => 'Submit';

  @override
  String get confirmSave => 'Save';

  @override
  String get channelOnly => 'Channel only';

  @override
  String get reviewAfterSave => 'Saved to the cloud and sent for review';

  @override
  String get publishAfterSubmit => 'Your post will enter the publishing queue.';

  @override
  String get uploadDraftDescription => 'Upload the selected files and save a video draft.';

  @override
  String get submitting => 'Submitting…';

  @override
  String get saving => 'Saving…';

  @override
  String get saveDraft => 'Save draft';

  @override
  String get savedToCloud => 'Saved to cloud';

  @override
  String get cancelledWithDraft => 'Upload canceled. Your edits are still here.';

  @override
  String get submit => 'Submit';

  @override
  String get save => 'Save';

  @override
  String get submitVideo => 'Upload video';

  @override
  String get postDraft => 'Post draft';

  @override
  String get writePost => 'New post';

  @override
  String get edit => 'Edit';

  @override
  String get preview => 'Preview';

  @override
  String get cancelUpload => 'Cancel upload';

  @override
  String get noCloudDraft => 'No cloud draft yet. Start writing here.';

  @override
  String get channelOnlySuffix => ' · Channel only';

  @override
  String get sensitive => 'Contains sensitive content';

  @override
  String get noPreview => 'Nothing to preview';

  @override
  String get previewInstructions => 'Switch to Edit and add a title or some text.';

  @override
  String get title => 'Title';

  @override
  String get postBody => 'Post text';

  @override
  String get tags => 'Tags';

  @override
  String get tagsHint => 'Up to 10, separated by commas';

  @override
  String get linkedVideo => 'Linked video (optional)';

  @override
  String get enterOv => 'Enter OV number';

  @override
  String get submitForReview => 'Submit for review';

  @override
  String get submitPost => 'Publish post';

  @override
  String get downloadResumed => 'Download resumed';

  @override
  String get downloadQueued => 'Queued for download';

  @override
  String get downloading => 'Downloading';

  @override
  String get savingDownload => 'Saving';

  @override
  String get pauseDownload => 'Pause download';

  @override
  String get downloaded => 'Offline';

  @override
  String get continueAction => 'Continue';

  @override
  String get resumeDownload => 'Resume download';

  @override
  String get download => 'Download';

  @override
  String get retryDownload => 'Retry download';

  @override
  String get paused => 'Paused';

  @override
  String get cancelDownload => 'Cancel download';

  @override
  String get removeTask => 'Remove download';

  @override
  String get createPost => 'Post';

  @override
  String get search => 'Search';

  @override
  String get noSections => 'No categories';

  @override
  String get signIn => 'Sign in';

  @override
  String get filteredOut => 'These results are blocked';

  @override
  String get continueLoading => 'Keep loading';

  @override
  String get manageFilters => 'Manage filters';

  @override
  String get noFavorites => 'No favorites yet';

  @override
  String get noLiveRooms => 'No live streams';

  @override
  String get noChannelItems => 'Nothing in this channel yet';

  @override
  String get noArt => 'No illustrations';

  @override
  String get noChannels => 'No channels';

  @override
  String get noMedia => 'No media';

  @override
  String get noFollowingUpdates => 'No new posts from creators you follow';

  @override
  String get noComments => 'No comments yet. Say hello!';

  @override
  String get noMessages => 'No messages yet';

  @override
  String get noNotices => 'No notices';

  @override
  String get noReplies => 'No replies yet';

  @override
  String get noMentions => 'No mentions yet';

  @override
  String get noContent => 'Nothing here yet';

  @override
  String get favoritesHelp => 'Tap Favorite on a video to find it here.';

  @override
  String get followingHelp => 'See what everyone else is sharing.';

  @override
  String get messagesHelp => 'Private conversations and system messages appear here.';

  @override
  String get browseAll => 'All posts';

  @override
  String get refresh => 'Refresh';

  @override
  String get all => 'All';

  @override
  String get unread => 'Unread';

  @override
  String get refreshInbox => 'Refresh inbox';

  @override
  String get pinnedConversation => 'Pinned conversation';

  @override
  String get pinConversation => 'Pin conversation';

  @override
  String get unpinConversation => 'Unpin conversation';

  @override
  String get reportType => 'Choose what to report';

  @override
  String get memberActions => 'More options';

  @override
  String get showAll => 'Show all';

  @override
  String get loadMore => 'Load more';

  @override
  String get advancedSettings => 'Advanced';

  @override
  String get advancedSettingsHelp => 'Experimental playback options and settings reset';

  @override
  String get popularWeek => 'This week';

  @override
  String get popularMonth => 'This month';

  @override
  String get popularQuarter => 'This quarter';

  @override
  String get aggregateSearch => 'Search all categories';

  @override
  String get videoCollections => 'Video collections';

  @override
  String get postCollections => 'Post collections';

  @override
  String get savedImages => 'Saved images';

  @override
  String get stickers => 'Stickers';

  @override
  String get noSavedImages => 'Save an image from the viewer’s options menu';

  @override
  String get noStickers => 'Add stickers from the image viewer to reuse their links';

  @override
  String get imageActions => 'Image options';

  @override
  String get saveImage => 'Save image to collection';

  @override
  String get removeImage => 'Remove saved image';

  @override
  String get saveSticker => 'Add as sticker';

  @override
  String get removeSticker => 'Remove sticker';

  @override
  String get imageNotReusable =>
      'This link uses temporary access parameters and can’t be saved or reused';

  @override
  String get imageSaved => 'Image exported';

  @override
  String get imageExportFailed => 'Couldn’t export the image. Try again.';

  @override
  String get quotedMessage => 'Jump to quoted message';

  @override
  String get quotedMessageUnavailable =>
      'The original message may have been recalled or isn’t loaded';

  @override
  String get closeImage => 'Close image';

  @override
  String get previousImage => 'Previous image';

  @override
  String get nextImage => 'Next image';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get fitWindow => 'Fit to window';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get retryOriginal => 'Couldn\'t load original. Retry';

  @override
  String get noImages => 'No images';

  @override
  String get artDetails => 'Artwork details';

  @override
  String get fullscreenGallery => 'Fullscreen gallery';

  @override
  String get imageCache => 'Image cache';

  @override
  String get diskImageCache => 'Disk cache';

  @override
  String get diskImageCacheHelp =>
      'Keep downloaded images on this device for faster repeat viewing.';

  @override
  String get imageMemoryLimit => 'Memory cache limit';

  @override
  String get reloadOriginal => 'Couldn\'t load original. Reload';

  @override
  String get viewImage => 'View image';

  @override
  String get collapseText => 'Show less';

  @override
  String get expandText => 'Read more';

  @override
  String get pickImage => 'Choose image from device';

  @override
  String get imageHost => 'Upload to OTTOhub · JPG, PNG, GIF, WebP';

  @override
  String get insertImageLink => 'Insert image link';

  @override
  String get insertHttpsImage => 'Insert HTTPS image link';

  @override
  String get invalidImageLink => 'Enter a valid HTTPS image link.';

  @override
  String get image => 'Image';

  @override
  String get imageTooLong => 'Shorten your text to make room for the image.';

  @override
  String get cancelImage => 'Cancel image insertion';

  @override
  String get insertImage => 'Insert image';

  @override
  String get history => 'History';

  @override
  String get historyHelp => 'Videos you watch will appear here.';

  @override
  String get watchLaterHelp => 'Open a video\'s menu and choose Add to Watch later.';

  @override
  String get downloadHelp => 'Tap Download on a video to watch it offline.';

  @override
  String get clearHistoryQuestion => 'Clear watch history and progress on this device?';

  @override
  String get clear => 'Clear';

  @override
  String get keepCloud => 'Cloud history will still be visible.';

  @override
  String get removedFromSaved => 'Removed from Watch later';

  @override
  String get undo => 'Undo';

  @override
  String get deleteDownloadQuestion => 'Delete this download?';

  @override
  String get delete => 'Delete';

  @override
  String get deleteDownloadFailed => 'Can\'t delete this download.';

  @override
  String get tasksFirst => 'Active first';

  @override
  String get recentlyWatched => 'Recently watched';

  @override
  String get recentlyAdded => 'Recently added';

  @override
  String get longestFirst => 'Longest first';

  @override
  String get largestFirst => 'Largest first';

  @override
  String get finished => 'Watched';

  @override
  String get deleteDownload => 'Delete download';

  @override
  String get remove => 'Remove';

  @override
  String get cloudFailed => 'Couldn\'t load cloud history';

  @override
  String get privateHistory => 'Private mode is on. Progress won\'t be saved here.';

  @override
  String get unfinished => 'Incomplete';

  @override
  String get inProgress => 'Unfinished';

  @override
  String get sort => 'Sort';

  @override
  String get cloudRetry => 'Couldn\'t load cloud history · Retry';

  @override
  String get matches => 'Matched ';

  @override
  String get localUnit => 'items';

  @override
  String get noMatches => 'No matching items';

  @override
  String get olderHelp => 'You can load earlier items.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get loadEarlier => 'Load earlier items';

  @override
  String get filterHint => 'Title, creator or ID';

  @override
  String get clearInput => 'Clear input';

  @override
  String get clearLocalHistory => 'Clear local history';

  @override
  String get removeLiveQuestion => 'Remove live account?';

  @override
  String get logoutLiveQuestion => 'Sign out of otoo.live?';

  @override
  String get removeCredentials => 'This removes the saved live session from this device.';

  @override
  String get quickLiveLogin => 'Quick sign-in to otoo.live';

  @override
  String get liveLogin => 'Sign in to otoo.live';

  @override
  String get checkingLive => 'Checking live account…';

  @override
  String get useSavedLive => 'Use saved live account';

  @override
  String get useMainAccount => 'Sign in with OTTOhub';

  @override
  String get liveOptions => 'Live account options';

  @override
  String get useOtherAccount => 'Use another account';

  @override
  String get removeLocalLive => 'Remove saved live account';

  @override
  String get retryInSettings => 'Try again in Settings → Accounts.';

  @override
  String get bothSignedIn => 'Signed in to OTTOhub and otoo.live';

  @override
  String get accountLogin => 'Sign in';

  @override
  String get liveLoginHelp => 'Use your OTTOhub UID or email and password for live streams.';

  @override
  String get loginHelp => 'Access followed posts, messages and cloud favorites.';

  @override
  String get enterAccount => 'Enter your UID or email.';

  @override
  String get accountId => 'UID or email';

  @override
  String get enterPassword => 'Enter your password.';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get alsoSignInLive => 'Also sign in to otoo.live';

  @override
  String get keepLive => 'Your existing live session will stay active.';

  @override
  String get replaceLive =>
      'Use the same credentials and replace the local live account on success.';

  @override
  String get sameLogin => 'Use these credentials for live streams.';

  @override
  String get quickNextTime => 'Quick sign-in next time';

  @override
  String get staySignedIn => 'Stay signed in';

  @override
  String get sessionOnly => 'Sign in again after closing the app.';

  @override
  String get storeBothSessions =>
      'Save separate sessions for each site. Passwords are never saved.';

  @override
  String get storeSession => 'Save the session only. Your password isn\'t stored.';

  @override
  String get signingInLive => 'Signing in to otoo.live…';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get home => 'Home';

  @override
  String get discover => 'Explore';

  @override
  String get profile => 'Me';

  @override
  String get noPublicWorks => 'No public posts';

  @override
  String get profileImage => 'View profile image';

  @override
  String get copyUid => 'Copy UID';

  @override
  String get uidCopied => 'UID copied';

  @override
  String get unfollow => 'Unfollow';

  @override
  String get followed => 'Following';

  @override
  String get followBack => 'Follow back';

  @override
  String get mutual => 'Mutuals';

  @override
  String get retryFollow => 'Retry follow status';

  @override
  String get unblockVideos => 'Unblock videos';

  @override
  String get messageHidden => 'Message hidden';

  @override
  String get read => 'Read';

  @override
  String get sent => 'Sent';

  @override
  String get messageActions => 'Message actions';

  @override
  String get selectMessageText => 'Select text';

  @override
  String get quoteReply => 'Quote';

  @override
  String get copy => 'Copy';

  @override
  String get recall => 'Unsend';

  @override
  String get messageCopied => 'Message copied';

  @override
  String get chooseChat => 'Choose a chat on the left';

  @override
  String get collapse => 'Collapse';

  @override
  String get expand => 'Expand';

  @override
  String get restorePrevious => 'Restore saved settings';

  @override
  String get homeChannels => 'Home channels';

  @override
  String get homeChannelHint => 'Select a startup channel. Keep at least one visible.';

  @override
  String get startPage => 'Startup page';

  @override
  String get loginMain => 'Sign in to OTTOhub';

  @override
  String get checkingAccount => 'Checking account…';

  @override
  String get guest => 'Guest';

  @override
  String get profileTitle => 'Profile';

  @override
  String get messages => 'Messages';

  @override
  String get recipientId => 'Enter recipient ID';

  @override
  String get startConversation => 'Start a chat';

  @override
  String get followingAutoReply => 'Following auto-reply';

  @override
  String get autoReplyEnabled => 'Enable auto-reply';

  @override
  String get followingAutoReplyHint => 'Turn off to keep the text or clear it to delete the reply.';

  @override
  String get switchLight => 'Light mode';

  @override
  String get switchDark => 'Dark mode';

  @override
  String get settings => 'Settings';

  @override
  String get storageFailed => 'Can\'t read or write local data. Check device storage.';

  @override
  String get recentHistory => 'Recently watched';

  @override
  String get recentFavorites => 'Recent favorites';

  @override
  String get studio => 'Creator studio';

  @override
  String get videoFilters => 'Video filters';

  @override
  String get privateMode => 'Private mode';

  @override
  String get privateSummary => 'History paused and previews hidden';

  @override
  String get pauseRecording => 'Pause search and playback history';

  @override
  String get showKeyboard => 'Show keyboard';

  @override
  String get enterVideoId => 'Enter video ID';

  @override
  String get searchScope => 'Search in';

  @override
  String get searchExamples => 'Enter keywords, an OV video ID, an OID user ID or a site link.';

  @override
  String get privateSearch => 'Private mode · Search history hidden and paused';

  @override
  String get searchPaused => 'Search history paused';

  @override
  String get searchHistory => 'Search history';

  @override
  String get doneEditing => 'Done';

  @override
  String get editHistory => 'Edit history';

  @override
  String get popularArtTags => 'Popular art tags';

  @override
  String get appearance => 'Appearance';

  @override
  String get settingsInterface => 'Interface & navigation';

  @override
  String get settingsPersonal => 'Accounts & messages';

  @override
  String get settingsMedia => 'Playback & content';

  @override
  String get settingsSystem => 'System';

  @override
  String get messageSettings => 'Messages & chat';

  @override
  String get messageSettingsSummary => 'Badges, conversation previews and public chat';

  @override
  String get appearanceSummary => 'Theme, colors, fonts and language';

  @override
  String get navigation => 'Navigation & home';

  @override
  String get navigationSummary => 'Start page, destinations, labels and scrolling';

  @override
  String get motion => 'Motion & interaction';

  @override
  String get motionSummary => 'Transitions, animation speed and haptics';

  @override
  String get accounts => 'Accounts';

  @override
  String get accountSummary => 'Main account, live account and automatic sign-in';

  @override
  String get playerSummary => 'Mini player, fullscreen, speed and gestures';

  @override
  String get danmaku => 'Danmaku';

  @override
  String get bulletSummary => 'Style, display area and blocked words';

  @override
  String get searchSummary => 'Default category, search history and trending tags';

  @override
  String get cards => 'Cards & posts';

  @override
  String get cardsSummary => 'Card details, post previews and comment order';

  @override
  String get viewer => 'Images & cache';

  @override
  String get viewerSummary => 'Gallery gestures, disk cache and memory limit';

  @override
  String get privacy => 'Privacy & profile';

  @override
  String get privacySummary => 'Shortcuts, previews, filters and private mode';

  @override
  String get searchSettings => 'Search settings';

  @override
  String get resetSettings => 'Restore defaults';

  @override
  String get resetQuestion => 'Restore default settings?';

  @override
  String get restore => 'Restore';

  @override
  String get resetNotice => 'Accounts, watch history and downloads will be kept.';

  @override
  String get preferencesFailure =>
      'Can\'t save preferences. Some settings may be lost when you restart.';

  @override
  String get tvNavigationSummary => 'Start page, sidebar, margins and remote focus';

  @override
  String get tvPlayerSummary => 'Fullscreen, speed and seeking';

  @override
  String get tvViewerSummary => 'Gallery toolbar and image cache';

  @override
  String get tvMotionSummary => 'Transitions and animation speed';

  @override
  String get aboutDetails => 'App version, updates and open-source licenses';

  @override
  String get signInHint => 'Sign in with UID or email';

  @override
  String get signOutMain => 'Sign out of OTTOhub';

  @override
  String get signOutQuestion => 'Sign out of OTTOhub?';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutDetails => 'Switch to guest history. Manage the live account separately.';

  @override
  String get clearSearchQuestion => 'Clear search history?';

  @override
  String get clearAction => 'Clear';

  @override
  String get clearSearchDetails => 'Remove all searches for this account on this device.';

  @override
  String get clearSearchHistory => 'Clear search history';

  @override
  String get noSearchHistory => 'No searches yet';

  @override
  String get navigationOrder => 'Arrange navigation';

  @override
  String get moveUp => 'Move up';

  @override
  String get moveDown => 'Move down';

  @override
  String get colorKeywords => 'Custom theme color HEX';

  @override
  String get liveKeywords => 'Sign in live account otoo.live';

  @override
  String get accountKeywords => 'Sign in main account OTTOhub';

  @override
  String get defaultFont => 'System default';

  @override
  String get serif => 'Serif';

  @override
  String get monospace => 'Monospace';

  @override
  String get motionPreferences => 'Motion preferences';

  @override
  String get motionStyle => 'Motion style';

  @override
  String get heroTransitions => 'Shared elements · Hero';

  @override
  String get pageTransitions => 'Page transitions only';

  @override
  String get reduceMotion => 'Reduce motion';

  @override
  String get motionSpeed => 'Animation speed';

  @override
  String get navigationMotion => 'Main page transitions';

  @override
  String get slide => 'Slide';

  @override
  String get fade => 'Fade';

  @override
  String get instant => 'Instant';

  @override
  String get reducedMotion => 'Motion reduced';

  @override
  String get motionDetails => 'Follows system and app motion settings';

  @override
  String get animateBars => 'Animate bar visibility';

  @override
  String get haptics => 'Haptic feedback';

  @override
  String get hapticsHelp => 'When navigating, changing settings and using playback gestures';

  @override
  String get predictiveBack => 'Predictive back';

  @override
  String get predictiveBackHelp =>
      'Preview the previous screen when swiping back on Android. Turning this off keeps normal back navigation.';

  @override
  String get predictiveBackStyle => 'Predictive back animation';

  @override
  String get predictiveBackShared => 'Shared element';

  @override
  String get predictiveBackFullscreen => 'Full-screen zoom';

  @override
  String get videoCovers => 'Video covers';

  @override
  String get heroVideoHelp => 'Expand the selected card into the player';

  @override
  String get liveCovers => 'Live covers';

  @override
  String get imagesAndArt => 'Images and art';

  @override
  String get galleryHelp => 'Return to the current image after swiping';

  @override
  String get profilePhotos => 'Avatars and profiles';

  @override
  String get homeSearch => 'Home search bar';

  @override
  String get miniTransitions => 'Player and mini player';

  @override
  String get miniBackHelp => 'Configure the Back button under Playback';

  @override
  String get showToolbar => 'Show toolbar by default';

  @override
  String get toolbarHelp => 'Tap an image to toggle the toolbar';

  @override
  String get swipeClose => 'Swipe down to close';

  @override
  String get swipeCloseHelp => 'Only when the image isn\'t zoomed in';

  @override
  String get zoomFactor => 'Double-tap zoom';

  @override
  String get miniPlayer => 'Mini player';

  @override
  String get miniWidth => 'Mini player width';

  @override
  String get widthSmall => 'Small · 40%';

  @override
  String get widthNormal => 'Standard · 54%';

  @override
  String get widthLarge => 'Large · 65%';

  @override
  String get widthHuge => 'Extra large · 80%';

  @override
  String get miniCorner => 'Starting corner';

  @override
  String get bottomRight => 'Bottom right';

  @override
  String get bottomLeft => 'Bottom left';

  @override
  String get topRight => 'Top right';

  @override
  String get topLeft => 'Top left';

  @override
  String get snapMini => 'Snap to the side after dragging';

  @override
  String get miniOnTap => 'Tap to return to the video';

  @override
  String get miniTapHelp => 'When off, tap to play or pause';

  @override
  String get themeColors => 'Theme and colors';

  @override
  String get themeMode => 'Theme';

  @override
  String themeModeCurrent(String mode) {
    return 'Theme: $mode';
  }

  @override
  String get tvTheme => 'TV default (dark)';

  @override
  String get systemDefault => 'System default';

  @override
  String get lightMode => 'Light';

  @override
  String get darkMode => 'Dark';

  @override
  String get dynamicColor => 'Use system colors';

  @override
  String get dynamicColorHelp => 'Use the selected theme color when unavailable';

  @override
  String get purple => 'Wisteria';

  @override
  String get berry => 'Berry';

  @override
  String get teal => 'Teal';

  @override
  String get indigo => 'Indigo';

  @override
  String get amber => 'Amber';

  @override
  String get moss => 'Moss';

  @override
  String get expressiveColors => 'Expressive colors';

  @override
  String get expressiveHelp => 'Boost contrast for manual theme colors';

  @override
  String get blackBackground => 'Pure black background in dark mode';

  @override
  String get textOptions => 'Text';

  @override
  String get interfaceFont => 'Interface font';

  @override
  String get legacySettings => 'Earlier settings';

  @override
  String get bars => 'Bottom bar and sidebar';

  @override
  String get bottomLabels => 'Bottom bar labels';

  @override
  String get alwaysShow => 'Always show';

  @override
  String get selectedOnly => 'Only when selected';

  @override
  String get alwaysHide => 'Always hide';

  @override
  String get barStyle => 'Navigation style';

  @override
  String get adaptive => 'Adaptive';

  @override
  String get floating => 'Floating';

  @override
  String get wideRail => 'Sidebar (wide screens)';

  @override
  String get railLabels => 'Show sidebar labels on wide screens';

  @override
  String get scrollGestures => 'Scrolling and gestures';

  @override
  String get hideBottomBar => 'Hide bottom bar on scroll';

  @override
  String get hideBottomHelp => 'Applies to fixed and floating bottom bars';

  @override
  String get hideSearch => 'Hide home search on scroll';

  @override
  String get barDistance => 'Scroll distance to hide bars';

  @override
  String get sensitiveScroll => 'Short · 12';

  @override
  String get normalScroll => 'Standard · 28';

  @override
  String get slowScroll => 'Long · 48';

  @override
  String get longScroll => 'Extra long · 80';

  @override
  String get tvNavigation => 'TV and remote';

  @override
  String get tvColumns => 'Cards per row';

  @override
  String get safeMargin => 'Screen margins';

  @override
  String get smallMargin => 'Small · 2%';

  @override
  String get mediumMargin => 'Medium · 3%';

  @override
  String get largeMargin => 'Large · 5%';

  @override
  String get tvRailLabels => 'Always show sidebar labels';

  @override
  String get tvRailHelp => 'Keep the sidebar expanded on wide screens';

  @override
  String get remoteTips => 'Remote tips';

  @override
  String get remoteTipsHelp => 'Show shortcuts in fullscreen';

  @override
  String get animateFocus => 'Focus zoom and sidebar animation';

  @override
  String get focusZoom => 'Focus zoom';

  @override
  String get pageLayout => 'Page layout';

  @override
  String get cardWidth => 'Video card width';

  @override
  String get denseWidth => 'Compact · 160';

  @override
  String get narrowWidth => 'Narrow · 200';

  @override
  String get normalWidth => 'Standard · 240';

  @override
  String get roomyWidth => 'Spacious · 280';

  @override
  String get largeWidth => 'Large · 360';

  @override
  String get videoCards => 'Video cards';

  @override
  String get homeList => 'List view on Home';

  @override
  String get homeListHelp => 'Covers beside titles in Home, channels and favorites';

  @override
  String get searchList => 'List view for video results';

  @override
  String get searchListHelp => 'Turn off for a grid';

  @override
  String get coverRatio => 'Cover ratio';

  @override
  String get cornerRadius => 'Corner radius';

  @override
  String get squareCorners => 'Square';

  @override
  String get smallRadius => 'Small · 6';

  @override
  String get normalRadius => 'Standard · 14';

  @override
  String get largeRadius => 'Large · 20';

  @override
  String get hugeRadius => 'Extra large · 28';

  @override
  String get titleLines => 'Title lines';

  @override
  String get oneLine => 'One line';

  @override
  String get twoLines => 'Two lines';

  @override
  String get threeLines => 'Three lines';

  @override
  String get titleSize => 'Title size';

  @override
  String get boldTitles => 'Bold titles';

  @override
  String get showAuthor => 'Show creator';

  @override
  String get showProgress => 'Show watch progress';

  @override
  String get showStats => 'Show card statistics';

  @override
  String get overlayStats => 'Show stats on covers';

  @override
  String get overlayHelp => 'Compact view without upload dates';

  @override
  String get oldestComments => 'Oldest comments first';

  @override
  String get commentOrderHelp =>
      'Turn off for newest first. You can change the order in each thread.';

  @override
  String get postPreview => 'Post preview';

  @override
  String get postLines => 'Max lines';

  @override
  String get postImages => 'Max images';

  @override
  String get playback => 'Playback';

  @override
  String get autoplay => 'Autoplay';

  @override
  String get resumePlayback => 'Resume where you left off';

  @override
  String get relatedTab => 'Separate tab for related videos';

  @override
  String get relatedTabHelp => 'When off, videos appear below the description';

  @override
  String get tvFullscreen => 'Open videos in fullscreen';

  @override
  String get collapsePaused => 'Swipe up to collapse paused video';

  @override
  String get collapsePausedHelp => 'Make room for details and comments. Resume to expand.';

  @override
  String get backFromVideo => 'Leaving the player';

  @override
  String get miniWhenPlaying => 'Minimize while playing, close when paused';

  @override
  String get alwaysStop => 'Always stop';

  @override
  String get alwaysMini => 'Always minimize';

  @override
  String get fullscreenControls => 'Fullscreen and controls';

  @override
  String get fullscreenDirection => 'Fullscreen orientation';

  @override
  String get followVideo => 'Match video';

  @override
  String get landscape => 'Always landscape';

  @override
  String get portrait => 'Always portrait';

  @override
  String get autoHideControls => 'Hide controls after';

  @override
  String get stayVisible => 'Keep visible';

  @override
  String get twoSeconds => '2 seconds';

  @override
  String get threeSeconds => '3 seconds';

  @override
  String get fourSeconds => '4 seconds';

  @override
  String get sixSeconds => '6 seconds';

  @override
  String get tenSeconds => '10 seconds';

  @override
  String get thirtySeconds => '30 seconds';

  @override
  String get lockPosition => 'Fullscreen lock button';

  @override
  String get left => 'Left';

  @override
  String get right => 'Right';

  @override
  String get hidden => 'Hidden';

  @override
  String get captureButton => 'Fullscreen screenshot button';

  @override
  String get captureHelp => 'Save the current frame using the button opposite the lock';

  @override
  String get fullscreenActions => 'Fullscreen actions';

  @override
  String get fullscreenClock => 'Show clock in fullscreen';

  @override
  String get batteryHelp => 'Time and battery level at the top in landscape';

  @override
  String get clockHelp => 'At the top in landscape';

  @override
  String get progressHint => 'Thin progress bar when controls are hidden';

  @override
  String get inlineOnly => 'Outside fullscreen only';

  @override
  String get fullscreenOnly => 'Fullscreen only';

  @override
  String get engineOptions => 'Player and defaults';

  @override
  String get useMpv => 'Use MPV';

  @override
  String get mpvHelp => 'Turn off to use the system player next time you open a video or stream';

  @override
  String get preload => 'Preload segments';

  @override
  String get preloadHelp => 'Buffer upcoming segments on direct MPV streams for slow networks';

  @override
  String get autoResume => 'Recover interrupted playback';

  @override
  String get autoResumeHelp =>
      'Retry from the last position or switch sources after buffering or disconnection';

  @override
  String get reconnect => 'Reconnect live streams automatically';

  @override
  String get defaultSpeed => 'Default speed';

  @override
  String get seekStep => 'Skip interval';

  @override
  String get fiveSeconds => '5 seconds';

  @override
  String get fifteenSeconds => '15 seconds';

  @override
  String get sixtySeconds => '60 seconds';

  @override
  String get gestures => 'Gestures';

  @override
  String get gestureHelp =>
      'Swipe horizontally to seek or vertically on the right to change volume';

  @override
  String get doubleTap => 'Double-tap to play or pause';

  @override
  String get doubleTapSeek => 'Double-tap edges to seek';

  @override
  String get centerTap => 'Double-tap the center to play or pause';

  @override
  String get holdSpeed => 'Hold to speed up';

  @override
  String get holdRate => 'Speed while holding';

  @override
  String get bulletFilters => 'Display and filters';

  @override
  String get mergeBullets => 'Merge repeated danmaku sent close together';

  @override
  String get coloredBullets => 'Keep danmaku colors';

  @override
  String get quarter => 'Top 25%';

  @override
  String get half => 'Top 50%';

  @override
  String get threeQuarters => 'Top 75%';

  @override
  String get small => 'Small';

  @override
  String get standard => 'Standard';

  @override
  String get large => 'Large';

  @override
  String get extraLarge => 'Extra large';

  @override
  String get bulletFont => 'Danmaku font';

  @override
  String get contentFilters => 'Content filters';

  @override
  String get blockedWords => 'Blocked words';

  @override
  String get wordsHelp => 'One word per line';

  @override
  String get wordsPrompt => 'Blocked words (one per line)';

  @override
  String get liveAccount => 'Live account';

  @override
  String get autoLive => 'Restore the otoo.live session on startup';

  @override
  String get autoLiveHelp =>
      'Only for saved sessions. You can still restore one manually when off.';

  @override
  String get signInLiveTogether => 'Also sign in to otoo.live by default';

  @override
  String get signInLiveTogetherHelp =>
      'Preselect the option on the OTTOhub sign-in form. You can uncheck it each time.';

  @override
  String get followLiveAccount => 'Switch otoo.live with OTTOhub';

  @override
  String get followLiveAccountHelp =>
      'When switching OTTOhub accounts, use the matching saved otoo.live session. If there is no match, sign out of the current live account without removing saved sessions.';

  @override
  String get liveFollowOff =>
      'Account following is off. The current otoo.live session will not change.';

  @override
  String get liveFollowSignedOut =>
      'OTTOhub account switched. No matching otoo.live session is saved.';

  @override
  String get liveSignedOut => 'Not signed in';

  @override
  String get videoRules => 'Title keywords, creators and individual videos';

  @override
  String get privacyProtection => 'Privacy';

  @override
  String get privateModeHelp =>
      'Pause searches and progress tracking. Ask OTTOhub to skip watch history.';

  @override
  String get sensitiveFilter => 'Blur sensitive images and ask before opening';

  @override
  String get showMessagePreview => 'Show message previews';

  @override
  String get messagePreviewHelp => 'Private mode hides message text in the chat list';

  @override
  String get showRecent => 'Show recently watched';

  @override
  String get recentHelp => 'Preview recently watched videos in your profile';

  @override
  String get showQueue => 'Show Watch later';

  @override
  String get queueHelp => 'Preview your Watch later list in your profile';

  @override
  String get showFavoritesPreview => 'Show recent favorites';

  @override
  String get favoritesPreviewHelp => 'Hidden in private mode';

  @override
  String get showStudio => 'Show Creator studio';

  @override
  String get searchRecords => 'Search activity';

  @override
  String get recordSearch => 'Save search history';

  @override
  String get recordSearchHelp => 'Hidden and paused in private mode';

  @override
  String get searchDiscovery => 'Explore search';

  @override
  String get artTagsHelp => 'Tap a tag to find artwork';

  @override
  String get resetPage => 'Reset this page';

  @override
  String get barPreview => 'Bottom bar preview';

  @override
  String get previewTitle => 'A late sunset above the clouds with friends';

  @override
  String get previewAuthor => 'Letters from the hills';

  @override
  String get cardPreview => 'Card preview';

  @override
  String get motionPreview => 'Motion preview';

  @override
  String get previewTransition => 'Preview cover transition';

  @override
  String get previewHelp => 'Tap to expand, go back to collapse';

  @override
  String get previewPage => 'Preview page transition';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get commonSettings => 'Common settings';

  @override
  String get noSettings => 'No matching settings. Try another keyword.';

  @override
  String get remote => 'Remote';

  @override
  String get motionKeyword => 'Motion';

  @override
  String get radiusKeyword => 'Corner';

  @override
  String get themeColor => 'Theme color';

  @override
  String get miniKeyword => 'Mini player';

  @override
  String get speedKeyword => 'Speed';

  @override
  String get privateKeyword => 'Private';

  @override
  String get barKeyword => 'Bottom bar';

  @override
  String get systemShare => 'Share via…';

  @override
  String get copyLink => 'Copy link';

  @override
  String get shareFailed => 'Sharing unavailable. Choose Copy link instead.';

  @override
  String get searchHome => 'Search OTTOhub';

  @override
  String get splitRatio => 'Pane width';

  @override
  String get resizeHelp => 'Adjust horizontally. Double-tap to reset.';

  @override
  String get studioLogin => 'Sign in to manage uploads and drafts';

  @override
  String get resumeUpload => 'Continue upload';

  @override
  String get resumeWriting => 'Continue writing';

  @override
  String get workAndDrafts => 'Works and drafts';

  @override
  String get pending => 'In review';

  @override
  String get approved => 'Approved';

  @override
  String get rejected => 'Rejected';

  @override
  String get noWorks => 'No uploads yet';

  @override
  String get members => 'Members';

  @override
  String get views => 'Views';

  @override
  String get noMatchingWorks => 'No matching uploads';

  @override
  String get moreWorks => 'Load more uploads to keep looking.';

  @override
  String get loadRetry => 'Couldn\'t load · Retry';

  @override
  String get workActions => 'Manage upload';

  @override
  String get copied => 'Copied';

  @override
  String get copyWorkTitle => 'Copy title';

  @override
  String get copyDescription => 'Copy description or text';

  @override
  String get repost => 'Repost';

  @override
  String get original => 'Original';

  @override
  String get other => 'Other';

  @override
  String get remix => 'Remixes';

  @override
  String get vocaloid => 'Vocaloid';

  @override
  String get drama => 'Theater';

  @override
  String get game => 'Games';

  @override
  String get nostalgia => 'Nostalgia';

  @override
  String get music => 'Music';

  @override
  String get changeCover => 'Change cover';

  @override
  String get chooseCover => 'Choose cover';

  @override
  String get videoUploaded => 'Video uploaded';

  @override
  String get replaceVideo => 'Replace video';

  @override
  String get chooseVideo => 'Choose video';

  @override
  String get copyright => 'Copyright';

  @override
  String get anonymous => 'Anonymous';

  @override
  String get backspace => 'Backspace';

  @override
  String get offline => 'Offline';

  @override
  String get savedForLater => 'Added to Watch later';

  @override
  String get titleKeyword => 'Title keyword';

  @override
  String get creator => 'Creator';

  @override
  String get individualVideo => 'Video';

  @override
  String get enterKeyword => 'Enter a title keyword';

  @override
  String get enterCreatorId => 'Enter creator UID';

  @override
  String get enterVideoNumber => 'Enter OV video ID';

  @override
  String get duplicateRule => 'This rule already exists.';

  @override
  String get unblocked => 'Unblocked';

  @override
  String get blocked => 'Blocked';

  @override
  String get blockHelp =>
      'Hide matching videos in feeds, search and recommendations. Keywords ignore case and creators are matched by UID. Applies to this account on this device.';

  @override
  String get unblock => 'Unblock';

  @override
  String get language => 'Language';

  @override
  String get languageGroup => 'Language preferences';

  @override
  String get playbackSection => 'Playback';

  @override
  String get playCount => 'Views';

  @override
  String viewedAt(String time) {
    return 'Watched to $time';
  }

  @override
  String today(String time) {
    return 'Today $time';
  }

  @override
  String yesterday(String time) {
    return 'Yesterday $time';
  }

  @override
  String videoLink(Object id) {
    return 'Video OV$id';
  }

  @override
  String postLink(Object id) {
    return 'Post OB$id';
  }

  @override
  String userLink(Object id) {
    return 'User OID$id';
  }

  @override
  String mediaLink(Object id) {
    return 'Media OMID$id';
  }

  @override
  String channelLink(Object id) {
    return 'Channel $id';
  }

  @override
  String artLink(Object id) {
    return 'Art $id';
  }

  @override
  String liveLink(Object id) {
    return 'Live room $id';
  }

  @override
  String sourceNumber(Object number) {
    return 'Source $number';
  }

  @override
  String downloadStatus(Object code) {
    return 'Video request failed ($code). Try again.';
  }

  @override
  String sizeLimit(String limit) {
    return 'File exceeds the $limit MB limit.';
  }

  @override
  String uploadStatus(Object code) {
    return 'Upload failed ($code).';
  }

  @override
  String skipSeconds(int seconds) {
    return 'Seek ±${seconds}s';
  }

  @override
  String playingAt(String speed) {
    return 'Playing at $speed';
  }

  @override
  String secondsDelta(String delta) {
    return '${delta}s';
  }

  @override
  String liveViewers(Object count) {
    return 'Live  ·  $count watching';
  }

  @override
  String switchSource(String source) {
    return 'Switch to $source';
  }

  @override
  String backupNotice(String source, String backup) {
    return '$source unavailable. Switched to $backup.';
  }

  @override
  String sourceChanged(String source) {
    return 'Switched to $source';
  }

  @override
  String skipAhead(int seconds) {
    return 'Forward ${seconds}s';
  }

  @override
  String skipBack(int seconds) {
    return 'Rewind ${seconds}s';
  }

  @override
  String videoViews(Object count) {
    return '$count views';
  }

  @override
  String postViews(Object count) {
    return '$count views';
  }

  @override
  String commentCount(Object count) {
    return 'Comments $count';
  }

  @override
  String replyTo(String author) {
    return 'Reply to $author';
  }

  @override
  String showReplies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count replies  ›',
      one: 'Show 1 reply  ›',
    );
    return '$_temp0';
  }

  @override
  String bulletSent(String time) {
    return 'Danmaku sent · $time';
  }

  @override
  String sendFailed(String reason) {
    return 'Couldn\'t send · $reason';
  }

  @override
  String sendBulletAt(String time) {
    return 'Send danmaku · $time';
  }

  @override
  String recallFailed(String reason) {
    return 'Couldn\'t unsend · $reason';
  }

  @override
  String notSent(String reason) {
    return 'Not sent · $reason';
  }

  @override
  String retryIssue(String reason) {
    return '$reason · Retry';
  }

  @override
  String get videoSingular => 'video';

  @override
  String get postSingular => 'post';

  @override
  String submitQuestion(String type) {
    return 'Submit this $type?';
  }

  @override
  String updateDraft(String type) {
    return 'Your existing $type draft will be updated in the cloud.';
  }

  @override
  String submitted(String type) {
    return 'Your $type was submitted.';
  }

  @override
  String checkSubmission(String reason) {
    return 'Draft saved. Check your uploads before submitting again · $reason';
  }

  @override
  String saveUnconfirmed(String action, String reason) {
    return '$action failed. Your edits are still here · $reason';
  }

  @override
  String tagsAdded(Object count) {
    return '$count of 10 tags added';
  }

  @override
  String forwarded(Object id) {
    return 'Reposted from OB$id';
  }

  @override
  String linkedId(Object id) {
    return 'Linked video · $id';
  }

  @override
  String mediaNumber(Object id) {
    return 'Media #$id';
  }

  @override
  String membersJoined(Object count) {
    return '$count joined';
  }

  @override
  String imageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String viewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count views',
      one: '1 view',
    );
    return '$_temp0';
  }

  @override
  String downloadComplete(String title) {
    return 'Downloaded · $title';
  }

  @override
  String categoryId(Object id) {
    return 'Category $id';
  }

  @override
  String loginToView(String section) {
    return 'Sign in to see $section';
  }

  @override
  String noResults(String section) {
    return 'No results in $section. Try another keyword.';
  }

  @override
  String imageIndex(int index, Object count) {
    return 'Image $index of $count';
  }

  @override
  String artIndex(int index) {
    return 'Art, image $index';
  }

  @override
  String imageInsertFailed(String reason) {
    return 'Couldn\'t insert image · $reason';
  }

  @override
  String noLocal(String section) {
    return '$section is empty';
  }

  @override
  String historyLoaded(Object count) {
    return '$count loaded';
  }

  @override
  String matchingRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String historyRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return '$_temp0';
  }

  @override
  String matchingItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String itemsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String usedSpace(String size) {
    return '$size used';
  }

  @override
  String searchIn(String category) {
    return 'Search $category';
  }

  @override
  String partialLogin(String issue) {
    return 'Signed in to OTTOhub only. $issue';
  }

  @override
  String liveWarning(String issue) {
    return 'Signed in to OTTOhub. otoo.live · $issue';
  }

  @override
  String loginTo(String site) {
    return 'Sign in to $site';
  }

  @override
  String profileFailed(String reason) {
    return 'Couldn\'t load profile · $reason';
  }

  @override
  String unfollowQuestion(String name) {
    return 'Unfollow $name?';
  }

  @override
  String messageSource(String title) {
    return 'From · $title';
  }

  @override
  String restored(String name) {
    return 'Restored “$name”';
  }

  @override
  String moveUpName(String name) {
    return 'Move $name up';
  }

  @override
  String moveDownName(String name) {
    return 'Move $name down';
  }

  @override
  String hideName(String name) {
    return 'Hide $name';
  }

  @override
  String tvSearchHint(String category) {
    return 'Search $category, enter an ID or paste a link';
  }

  @override
  String searchHint(String category) {
    return 'Search $category or paste a link';
  }

  @override
  String openLink(String label) {
    return 'Open $label';
  }

  @override
  String searchFor(String category, String query) {
    return 'Search $category for “$query”';
  }

  @override
  String deleteWord(String word) {
    return 'Remove $word';
  }

  @override
  String localRecords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count searches on this device',
      one: '1 search on this device',
    );
    return '$_temp0';
  }

  @override
  String columns(Object count) {
    return '$count columns';
  }

  @override
  String rows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String localRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rules on this device',
      one: '1 rule on this device',
    );
    return '$_temp0';
  }

  @override
  String loadingSection(String section) {
    return 'Loading $section';
  }

  @override
  String leftWidth(int percent) {
    return 'Left pane $percent%';
  }

  @override
  String itemsLoaded(Object count) {
    return '$count loaded';
  }

  @override
  String totalLikes(Object count) {
    return '$count likes received';
  }

  @override
  String likesCount(Object count) {
    return '$count likes';
  }

  @override
  String commentsCount(Object count) {
    return '$count comments';
  }

  @override
  String copyId(Object id) {
    return 'Copy ID · $id';
  }

  @override
  String collaboration(Object count) {
    return 'Collaboration · $count creators';
  }

  @override
  String showImage(int index) {
    return 'View image $index';
  }

  @override
  String watching(Object count) {
    return '$count watching';
  }

  @override
  String likeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count likes',
      one: '1 like',
    );
    return '$_temp0';
  }

  @override
  String promptRequired(String prompt) {
    return '$prompt';
  }

  @override
  String addRule(String type) {
    return 'Add $type';
  }

  @override
  String noRules(String type) {
    return 'No blocks · $type';
  }

  @override
  String get follow => 'Follow';

  @override
  String get registerLink => 'New here? Create an account';

  @override
  String get resetLink => 'Forgot password?';

  @override
  String get returnToLogin => 'Back to sign in';

  @override
  String get registerAccount => 'Create account';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get registrationHelp => 'Register with your email, then sign in to OTTOhub.';

  @override
  String get passwordHelp => 'Reset your OTTOhub password with the email linked to your account.';

  @override
  String get email => 'Email address';

  @override
  String get invalidEmail => 'Enter a valid email address';

  @override
  String get verificationCode => 'Email verification code';

  @override
  String get checkCode => 'Enter the code from your email';

  @override
  String get sendCode => 'Send code';

  @override
  String get sentCode => 'Check your email for the code';

  @override
  String resendCode(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordMismatch => 'Passwords do not match';

  @override
  String get registerSuccess => 'Account created. Sign in to continue.';

  @override
  String get resetSuccess => 'Password reset. Sign in with your new password.';

  @override
  String get invalidCode => 'Invalid or expired code. Request a new one.';

  @override
  String get emailTaken => 'This email is registered. Sign in or reset your password.';

  @override
  String get emailUnknown => 'This email is not registered.';

  @override
  String get passwordRejected => 'Try a different password.';

  @override
  String get accountRequestFailed => 'Check your details and try again.';

  @override
  String get agreeDocuments =>
      'I have read and agree to the OTTOhub privacy policy and terms of service';

  @override
  String get serviceTerms => 'Terms of service';

  @override
  String get servicePrivacy => 'Privacy policy';

  @override
  String get documentFromDownload =>
      'The main site is unavailable. Showing the OTTOhub Download Center edition.';

  @override
  String accountNumber(String id) {
    return 'UID $id';
  }

  @override
  String get creatorIntroHint => 'Describe your video. Markdown supported.';

  @override
  String get postEditorHint => 'Markdown supported';

  @override
  String get openDestination => 'Start page';

  @override
  String get lastDestination => 'Last page (except in private mode)';

  @override
  String get homeStartTab => 'Default Home tab';

  @override
  String get timelineStartTab => 'Default Posts tab';

  @override
  String get discoverStartTab => 'Default Discover tab';

  @override
  String get smartTimeline => 'Following when signed in, otherwise all posts';

  @override
  String get navigationHint =>
      'Keep at least two destinations. Profile keeps settings within reach.';

  @override
  String get availableItems => 'Available';

  @override
  String get selectedItems => 'Visible';

  @override
  String addName(String name) {
    return 'Add $name';
  }

  @override
  String get profileShortcuts => 'Profile shortcuts';

  @override
  String get profileShortcutHint =>
      'Choose and arrange the shortcuts below your account. You can hide all of them.';

  @override
  String get profileColumns => 'Maximum shortcuts per row';

  @override
  String get previewLimit => 'Videos per preview';

  @override
  String previewAmount(int count) {
    return '$count videos';
  }

  @override
  String get themeShortcut => 'Show theme switch';

  @override
  String get showSearchAvatar => 'Show profile in the search bar';

  @override
  String get showSearchMessages => 'Show messages in the search bar';

  @override
  String get fullscreenShortcuts => 'Full-screen button layout';

  @override
  String get fullscreenShortcutHint =>
      'Arrange actions in the top right. Download only appears for supported videos.';

  @override
  String get defaultSearchTab => 'Default search category';

  @override
  String get focusSearch => 'Focus the search field on open';

  @override
  String get displaySearchHistory => 'Show recent searches';

  @override
  String get displaySearchHistoryHelp =>
      'Hiding keeps the saved history. Private mode always hides it.';

  @override
  String get tvHistory => 'Show History in sidebar';

  @override
  String get tvSaved => 'Show Watch later in sidebar';

  @override
  String get showViews => 'Show views and live viewers';

  @override
  String get showLikes => 'Show like counts';

  @override
  String get showDuration => 'Show video duration';

  @override
  String get showDate => 'Show publish date';

  @override
  String get showDateHelp => 'Shown below or beside the cover when space permits';

  @override
  String get queueBadge => 'Show Watch later badge on covers';

  @override
  String get submitVideoHint => 'Submit your video to OTTOhub';

  @override
  String get noChatMessages => 'No messages in this room yet';

  @override
  String get channelHeading => 'Channel directory';

  @override
  String get channelIntro => 'Browse channels and find shared interests';

  @override
  String get siteMotto => 'Videos and community';

  @override
  String get memeGlossary => 'Meme Chinese glossary';

  @override
  String get memeGlossaryHint => 'Search either Chinese wording';

  @override
  String get memeGuide => 'Turn off an entry to keep its standard Chinese wording.';

  @override
  String get memeInactive => 'Choices apply when you switch to Meme Chinese.';

  @override
  String memeCount(int count) {
    return '$count enabled';
  }

  @override
  String get memeEmpty => 'No matching entries';

  @override
  String get memeDisabled => 'Disabled';

  @override
  String get memeEnableAll => 'Enable all';

  @override
  String get memeRestore => 'All meme wording restored';

  @override
  String get memeWeb => 'OTTOhub web';

  @override
  String get memeAndroid => 'OTTOhub Android';

  @override
  String get memeSekiya => 'Sekiya adaptation';

  @override
  String get memeOnlyOfficial => 'Use official phrases only';

  @override
  String get memeFiltered => 'Using official phrases only';

  @override
  String get memeOriginal => 'Official phrases';

  @override
  String get hotPostsLabel => 'Popular';

  @override
  String get memeSectionAccount => 'Account';

  @override
  String get memeSectionFavorites => 'Favorites';

  @override
  String get memeSectionDiscovery => 'Browsing';

  @override
  String get memeSectionPlayer => 'Playback';

  @override
  String get memeSectionBullets => 'Danmaku';

  @override
  String get memeSectionConversation => 'Conversation';

  @override
  String get memeSectionCreator => 'Creator';

  @override
  String get memeSectionAppearance => 'Appearance';

  @override
  String get favoriteVideos => 'Saved videos';

  @override
  String get favoritePosts => 'Saved posts';

  @override
  String get favoriteStartTab => 'Open Favorites on';

  @override
  String get noFavoritePosts => 'No favorite posts yet';

  @override
  String get favoritePostsHelp => 'Tap Favorite on a post to find it here.';

  @override
  String get favoriteError => 'Unable to update favorites';

  @override
  String get favoriteListError => 'Unable to load favorites. Try again later.';

  @override
  String get bulletSendError => 'Unable to send your comment';

  @override
  String get bulletPosition => 'Comment position';

  @override
  String get bulletColor => 'Comment color';

  @override
  String get retapAction => 'Tap the current feed again';

  @override
  String get retapOff => 'Keep my place';

  @override
  String get retapTop => 'Scroll to the top';

  @override
  String get retapRefresh => 'Scroll up, or refresh if already at the top';

  @override
  String get tvFavorites => 'Show Favorites in the sidebar';

  @override
  String get tvDownloads => 'Show Downloads in the sidebar';

  @override
  String get serviceRules => 'Content moderation rules';

  @override
  String get chatConnecting => 'Connecting to chat…';

  @override
  String get chatReady => 'Connected';

  @override
  String get chatRetrying => 'Reconnecting soon';

  @override
  String get chatDenied => 'Check your main account sign-in';

  @override
  String get chatOffline => 'Disconnected';

  @override
  String get chatReadOnly => 'Read only';

  @override
  String get chatReconnect => 'Reconnect';

  @override
  String chatOnline(int count) {
    return '$count online';
  }

  @override
  String get chatMuted => 'You are muted';

  @override
  String chatUntil(String time) {
    return 'Muted until $time';
  }

  @override
  String get chatPin => 'Pinned announcement';

  @override
  String get chatHint => 'Message the public room';

  @override
  String get chatOptions => 'Chat settings';

  @override
  String get chatBlocked => 'Blocked in chat';

  @override
  String get chatNoBlocks => 'No one blocked in chat';

  @override
  String get chatBlock => 'Block in chat';

  @override
  String chatBlockHelp(String name) {
    return 'Hide messages and quotes from $name in chat. Main-site follows and blocks stay the same.';
  }

  @override
  String get chatDelete => 'Delete your public message?';

  @override
  String get chatUnknown => 'Delivery unconfirmed. Check the conversation before resending.';

  @override
  String get chatRefused => 'Message rejected. Draft kept.';

  @override
  String get chatTooFast => 'Sending too often. Try again shortly.';

  @override
  String get chatSensitive => 'Edit the message to meet the content rules.';

  @override
  String get chatQuoteInvalid => 'Original unavailable. Remove the quote.';

  @override
  String get chatQuoteHidden => 'Message deleted or blocked';

  @override
  String get chatLimit => 'Limit of 300. Some emoji count as two.';

  @override
  String get chatActionFailed => 'Change unconfirmed. Refresh to check.';

  @override
  String get chatTime => 'Show message times';

  @override
  String get chatPinned => 'Show pinned announcement';

  @override
  String get chatCompact => 'Compact messages';

  @override
  String get chatEnter => 'Press Enter to send';

  @override
  String get chatRoomHelp =>
      'Public messages are visible in the room. Keep passwords, verification codes and contact details private.';

  @override
  String get pageTabs => 'Page tabs';

  @override
  String get pageTabHelp =>
      'Reorder or hide tabs. Keep at least one. If the default is hidden the first visible tab opens.';

  @override
  String get timelineTabs => 'Posts tabs';

  @override
  String get exploreTabs => 'Explore tabs';

  @override
  String get searchTabs => 'Search categories';

  @override
  String get messagesTabs => 'Message tabs';

  @override
  String get authorTabs => 'Profile work tabs';

  @override
  String get studioTabs => 'Studio tabs';

  @override
  String collectionTabs(String name) {
    return '$name tabs';
  }

  @override
  String get hiddenWorks => 'No public works in the visible tabs';

  @override
  String get editTabs => 'Edit tabs';

  @override
  String get reportContent => 'Report';

  @override
  String get reportTarget => 'Reporting';

  @override
  String get reportTip =>
      'Describe the issue without sharing private details. The platform reviews your report.';

  @override
  String get reportReason => 'Reason for report';

  @override
  String get reportSend => 'Submit report';

  @override
  String get reportDone => 'Report submitted';

  @override
  String get reportFailed => 'Submission unconfirmed. Your reason is still here.';

  @override
  String get reportVideo => 'Video';

  @override
  String get reportPost => 'Post';

  @override
  String get reportVideoComment => 'Video comment';

  @override
  String get reportPostComment => 'Post comment';

  @override
  String get reportAvatar => 'Avatar';

  @override
  String get reportHorizontal => 'Landscape cover';

  @override
  String get reportVertical => 'Portrait cover';

  @override
  String get reportMedia => 'Media';

  @override
  String get siteBlocks => 'Main-site block list';

  @override
  String get siteBlock => 'Block on OTTOhub';

  @override
  String get siteUnblock => 'Unblock on OTTOhub';

  @override
  String get siteBlocksHelp =>
      'Synced to your OTTOhub account. Chat blocks and local video filters have separate controls.';

  @override
  String get siteNoBlocks => 'No one blocked on OTTOhub';

  @override
  String get siteActions => 'User safety';

  @override
  String get siteBlockFailed => 'Change unconfirmed. Check the block list later.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get profileName => 'Display name';

  @override
  String get profileBio => 'Bio';

  @override
  String get profilePublic => 'Your name and bio are visible on your public profile.';

  @override
  String get profileImages => 'Avatar and profile covers';

  @override
  String get profileImagesHelp => 'Change your avatar or either profile cover';

  @override
  String get profileImageReviewHelp =>
      'The landscape cover is for wider layouts; the portrait cover is for narrower layouts. Submitted images may need review before appearing publicly.';

  @override
  String profileImagePreview(String name) {
    return 'Preview: $name';
  }

  @override
  String get profileImageSubmit => 'Submit image';

  @override
  String profileImageSubmitted(String name) {
    return '$name submitted. It may need review before appearing publicly.';
  }

  @override
  String get profileImageTooLarge => 'Choose an image no larger than 10 MB.';

  @override
  String get profileImagePickFailed => 'Could not read this image. Try another one.';

  @override
  String profileImageUploadFailed(String issue) {
    return 'Could not confirm the image submission. $issue';
  }

  @override
  String get profileSaved => 'Profile updated';

  @override
  String get profileError => 'Could not confirm changes. Check your input and try again.';

  @override
  String get profileSaveConfirm => 'Save these changes on OTTOhub?';

  @override
  String get profileDiscard => 'Discard profile changes?';

  @override
  String get profileLeave => 'Discard';

  @override
  String get privacyCenter => 'Privacy and community safety';

  @override
  String get privacyEntryHint =>
      'Data use, local records, terms, moderation rules and account deletion';

  @override
  String get clientNotice => 'How Sekiya uses data';

  @override
  String get clientIndependent =>
      'Sekiya is a third-party client. Browsing requests content from OTTOhub and media hosts. They receive your IP address and requested content IDs. Searches send the query to the service.';

  @override
  String get clientAccounts =>
      'The selected site receives your sign-in details. Remembered sessions use system secure storage. Sekiya does not store passwords. OTTOhub and otoo.live have independent sessions. Sign out of each separately.';

  @override
  String get clientLocal =>
      'Settings stay on this device. Watch progress, search history, Watch later, filters and downloads are stored per account and remain after sign-out. Signed-in playback progress can sync to OTTOhub.';

  @override
  String get clientCommunity =>
      'Posts, comments, danmaku and room messages may be public. Joining chat exchanges your main sign-in for a chat session. Private messages and reports go to the platform. Unsent chat drafts stay in memory. Selected uploads go to the platform or its storage provider.';

  @override
  String get clientOther =>
      'Live streams use otoo.live and the selected stream provider. Sharing passes selected content to the system share sheet. Copying writes to the clipboard. Private mode pauses search history and playback progress. Content still loads from online services.';

  @override
  String get localData => 'Data on this device';

  @override
  String get localDataHelp =>
      'Applies to the current account on this device. Cloud records, downloads and Watch later are managed separately.';

  @override
  String get accountRights => 'Profile and account deletion';

  @override
  String get accountRightsHelp =>
      'To request account deletion, contact OTTOhub through Feedback in the official app. Check the current privacy policy for details. Signing out or clearing local records keeps your account active. Contact otoo.live separately for a live account.';

  @override
  String get communityHelp => 'Reports and blocking';

  @override
  String get communityHelpText =>
      'Report videos, posts, comments and media from their actions. Use the profile menu to block a user or report an avatar or cover. Tap a public chat message to block its sender. For other content, include its ID in feedback to the official app.';

  @override
  String get platformDocuments => 'OTTOhub documents';

  @override
  String get siteChangeBlock => 'Block or unblock on OTTOhub';

  @override
  String get bulletReports => 'Report danmaku';

  @override
  String get bulletReportHint => 'Choose a danmaku to report';

  @override
  String levelPoints(int count) {
    return '$count XP';
  }

  @override
  String nextLevel(int count) {
    return '$count XP to the next level';
  }

  @override
  String get creatorFilter => 'Choose a creator';

  @override
  String get moreCreators => 'More creators';

  @override
  String get creatorEmpty => 'No posts from this creator yet';

  @override
  String get creatorRetry => 'Reload creators';

  @override
  String get mdHeading => 'Heading';

  @override
  String get mdBold => 'Bold';

  @override
  String get mdItalic => 'Italic';

  @override
  String get mdStrike => 'Strikethrough';

  @override
  String get mdQuote => 'Block quote';

  @override
  String get mdList => 'Bulleted list';

  @override
  String get mdOrdered => 'Numbered list';

  @override
  String get mdCode => 'Inline code';

  @override
  String get mdBlock => 'Code block';

  @override
  String get mdLink => 'Insert link';

  @override
  String get mdUndo => 'Undo edit';

  @override
  String get mdRedo => 'Redo edit';

  @override
  String get preloadPage => 'Predictive loading';

  @override
  String get preloadPageHelp =>
      'Preload the next page of public lists based on scroll speed. May use more data. Off in incognito mode.';

  @override
  String get messageBadge => 'Message badge';

  @override
  String get badgeDot => 'Red dot';

  @override
  String get badgeNumber => 'Unread count';

  @override
  String get splitLine => 'Show divider between panes';

  @override
  String get splitLineHelp =>
      'When off, only the resize handle remains. Double-tap it to reset the split.';

  @override
  String get videoAutoplayHelp => 'Start playback when you open a video or an offline download';

  @override
  String get liveAutoplay => 'Play live streams on entry';

  @override
  String get switchAccount => 'Switch account';

  @override
  String get addAccount => 'Add account';

  @override
  String get currentAccount => 'Current account';

  @override
  String get removeAccount => 'Remove account';

  @override
  String get removeAccountHelp =>
      'This removes the saved sign-in from this device and keeps local history.';

  @override
  String get accountSwitchHelp => 'Switch between OTTOhub accounts saved with Keep me signed in.';

  @override
  String get temporaryAccount => 'Your current sign-in is temporary. Switching will sign you out.';

  @override
  String get mainExpired => 'Your saved sign-in expired. Sign in again.';

  @override
  String get relations => 'Following and followers';

  @override
  String get noFollowingUsers => 'No accounts followed yet';

  @override
  String get noFans => 'No followers yet';

  @override
  String get noRelationAccess => 'This list is not available';

  @override
  String get firstSetup => 'Quick setup';

  @override
  String get welcomeTitle => 'Welcome to Sekiya';

  @override
  String get welcomeHelp =>
      'Choose your language and appearance. You can change them anytime in Settings.';

  @override
  String get welcomePlay => 'How should playback start?';

  @override
  String get welcomePlayHelp =>
      'Choose how videos and live streams start and how you see unread messages.';

  @override
  String get welcomeAccount => 'Sign in or look around';

  @override
  String get welcomeAccountHelp =>
      'Sign in to OTTOhub for followed posts, messages, and cloud favorites, or to otoo.live for live chat. You can also get started as a guest.';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeNext => 'Next';

  @override
  String get welcomeDone => 'Get started';

  @override
  String get exportVideo => 'Export video';

  @override
  String get exportComplete => 'Video exported';

  @override
  String get exportFailed => 'Could not export. Check the file and destination.';

  @override
  String get exportBusy => 'Exporting';

  @override
  String get notificationsUnread => 'Unread messages';

  @override
  String get markAllRead => 'Mark all read';
}
