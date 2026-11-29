import 'strings_teacher_en.dart';
import 'strings_profile_en.dart';
import 'strings_memories_en.dart';
import 'strings_play_en.dart';

/// English dictionary. Same keys as `strings_id.dart`.
const Map<String, String> kStringsEn = {
  ...kStringsTeacherEn,
  ...kStringsProfileEn,
  ...kStringsMemoriesEn,
  ...kStringsPlayEn,
  // Common
  'common.next': 'NEXT',
  'common.save': 'SAVE',
  'common.back': 'Back',
  'common.close': 'Close',
  'common.later': 'Maybe later',
  'common.skip': 'Skip',
  'common.retry': 'Try again',
  'common.loading': 'Loading',
  'common.errorTitle': 'Something went wrong',
  'common.errorBody': 'Please try again in a moment. Your data is safe.',

  // Bottom navigation
  'nav.adventure': 'Adventure',
  'nav.challenges': 'Challenges',
  'nav.memories': 'Memories',
  'nav.profile': 'Profile',

  // Field
  'field.showPassword': 'Show password',
  'field.hidePassword': 'Hide password',

  // Onboarding
  'onboarding.stepOf': 'Step {n} of {total}',

  // Top bar
  'topbar.switchProfile': 'Switch child: {name}',
  'topbar.fish': '{n} fish',
  'topbar.search': 'Search missions',
  'topbar.notifications': 'Notifications',

  // Splash and language (14, 23)
  'splash.tagline': 'Fun adventures away from screens',
  'splash.loading': 'Loading the adventure...',
  'lang.question': 'Hi! Pick a language first.',
  'lang.note': 'You can change it anytime in Settings',

  // Account type (01)
  'account.question': "Hi, I'm {mascot}! Who's going to play with me?",
  'account.parentTitle': 'Parent',
  'account.parentDesc':
      'Play together with your little ones at home. Works for several children.',
  'account.parentExample':
      'Example: Rafi, Nara, and Dimas play on one account, each with their own level.',
  'account.teacherTitle': 'Teacher',
  'account.teacherDesc':
      'Fun activities in class. Just register the class, no student data.',
  'account.teacherExample':
      'Example: Kindergarten B, 24 students. Only the count is saved, never names.',
  'account.note':
      "The account type can't be changed later. Teacher accounts don't store student data.",

  // Register or sign in (15)
  'auth.tabRegister': 'Sign up',
  'auth.tabLogin': 'Sign in',
  'auth.titleRegisterParent': 'Create a Parent account',
  'auth.titleRegisterTeacher': 'Create a Teacher account',
  'auth.titleLogin': 'Welcome back!',
  'auth.subRegister': 'It only takes a minute.',
  'auth.subLogin': "Continue your little one's adventure.",
  'auth.name': 'Nickname',
  'auth.namePlaceholder': 'Example: Dinda',
  'auth.email': 'Email',
  'auth.emailPlaceholder': 'Example: mom@email.com',
  'auth.password': 'Password',
  'auth.passwordHelper': 'At least 8 characters',
  'auth.forgot': 'Forgot password?',
  'auth.ctaRegister': 'Create account',
  'auth.ctaLogin': 'Sign in',
  'auth.or': 'or',
  'auth.recent': 'Sign in again as',
  'auth.errName': 'Please fill in your nickname first.',
  'auth.errEmail': "Oops, that email isn't complete. Example: name@gmail.com",
  'auth.errPassword': 'Password needs at least 8 characters.',
  'auth.errEmailTaken':
      'This email is already registered. Try signing in instead.',
  'auth.errInvalidCredentials':
      "The email or password doesn't match. Please try again.",
  'auth.errProfileSetup':
      'Your account was created but some details are missing. Try signing in with the same email and password.',
  'auth.errNetwork':
      'The connection is unstable. Please try again in a moment.',
  'auth.errGeneric': "That didn't work. Please try again in a moment.",

  // Forgot password (43)
  'forgot.title': 'Forgot your password?',
  'forgot.body':
      "Don't worry, {mascot} will send you a link to make a new one.",
  'forgot.email': 'Account email',
  'forgot.cta': 'Send reset link',
  'forgot.sentTitle': 'Link sent',
  'forgot.sentBody':
      "Check the inbox of {email}. Nothing there? Look in spam or resend in {time}.",
  'forgot.resend': 'Resend',
  'forgot.back': 'Back to sign in',

  // Child setup (16, 24, 25, 26, 27)
  'child.question': "What's your little hero's name?",
  'child.avatar': 'Pick an avatar',
  'child.avatarN': 'Avatar {n}',
  'child.name': 'Nickname',
  'child.namePlaceholder': 'Example: Rafi',
  'child.nameHelper': 'A nickname is enough. You can change it anytime.',
  'child.age': 'How old are they?',
  'child.years': 'years',
  'child.ageN': '{n} years old',
  'interests.question': 'What does {name} love to do?',
  'interests.hint': 'Pick up to 3',
  'interests.count': '{n} of 3 picked',
  'interests.max': 'Up to 3 choices',
  'interest.gambar': 'Drawing',
  'interest.baca': 'Reading',
  'interest.bicara': 'Talking',
  'interest.musik': 'Music',
  'interest.olahraga': 'Sports',
  'interest.masak': 'Cooking',
  'learning.question': 'How does {name} learn best?',
  'learning.hint': 'You can pick more than one',
  'learning.count': '{n} of 3 picked',
  'learning.visual': 'Visual',
  'learning.visualDesc': 'Through pictures, colors, and examples',
  'learning.auditory': 'Auditory',
  'learning.auditoryDesc': 'Through stories, songs, and chatting',
  'learning.kinesthetic': 'Kinesthetic',
  'learning.kinestheticDesc': 'Through moving and trying things',
  'learning.unsureTitle': "Not sure? That's fine",
  'learning.unsureBody':
      'Most kids learn with a mix of all three. {mascot} will learn from the reflection after each mission.',
  'skills.question': 'Which skills would you like {name} to grow?',
  'skills.hint': 'Pick up to 3. {mascot} adjusts the missions',
  'skill.cognitive': 'Cognitive',
  'skill.empathy': 'Empathy',
  'skill.creativity': 'Creativity',
  'skill.literacy': 'Literacy',
  'skill.motoric': 'Motor skills',
  'more.title': '{name} is ready for adventure!',
  'more.edit': "Edit {name}'s details",
  'more.question':
      'Any other little ones at home? They can join missions with {name}.',
  'more.note':
      'One account works for up to 5 children. When a mission starts, you choose who joins.',
  'more.add': 'Add a child',
  'more.saving': "Saving your little one's details",
  'more.saveFailed': "The details weren't saved yet. Please try again.",

  // Daily goal (17)
  'goal.question': 'How long do you want to play with {name} each day?',
  'goal.minutes': 'minutes',
  'goal.recommended': 'Recommended',
  'goal.note':
      'This goal fills your streak crystals. You can change it anytime in Settings.',
  'goal.santai': 'Relaxed',
  'goal.santaiDesc': 'A little but often, good for busy days',
  'goal.rutin': 'Regular',
  'goal.rutinDesc': 'One short mission every day',
  'goal.serius': 'Serious',
  'goal.seriusDesc': 'Two missions or one long mission',
  'goal.penuh': 'Full',
  'goal.penuhDesc': 'For relaxed weekends',

  // Notification permission (28)
  'notif.title': 'May {mascot} remind you?',
  'notif.body':
      "One reminder a day, only when the goal isn't met yet. No guilt-trip messages.",
  'notif.preview': 'Sample reminder',
  'notif.previewText':
      "{mascot} has the apron on. Make biscuit balls with {name} this afternoon?",
  'notif.time': 'Reminder time',
  'notif.morning': 'Morning',
  'notif.afternoon': 'Afternoon',
  'notif.evening': 'Evening',
  'notif.allow': 'Allow',

  // Class setup (29, placeholder until Phase 7)
  'class.placeholderTitle': 'Your class will be ready soon',
  'class.placeholderBody':
      "Class setup for Teacher accounts is on its way. Meanwhile, you can look at the missions first.",
  'class.placeholderCta': 'See missions',

  // Debug gallery
  'dev.galleryTitle': 'Widget gallery',
  'dev.reduceMotion': 'Reduce motion',
};
