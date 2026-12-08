#!/usr/bin/env python3
"""Fails if a Firebase App Distribution screen would start without a theme.

The SDK's InstallActivity, SignInResultActivity and FeedbackActivity extend
AppCompatActivity, which crashes on start ("You need to use a Theme.AppCompat
theme") unless it gets an AppCompat theme. They declare none, and this app's
<application> has none, so the app itself must give each one a theme.

Usage: tool/check_update_activity_themes.py <merged AndroidManifest.xml>
"""
import sys
import xml.etree.ElementTree as ET

A = '{http://schemas.android.com/apk/res/android}'
NEEDS_APPCOMPAT = [
    'com.google.firebase.appdistribution.impl.InstallActivity',
    'com.google.firebase.appdistribution.impl.SignInResultActivity',
    'com.google.firebase.appdistribution.impl.FeedbackActivity',
]

app = ET.parse(sys.argv[1]).getroot().find('application')
app_theme = app.get(A + 'theme')
themes = {a.get(A + 'name'): a.get(A + 'theme') for a in app.iter('activity')}
missing = [n for n in NEEDS_APPCOMPAT if not (themes.get(n) or app_theme)]
for name in NEEDS_APPCOMPAT:
    print(f'{name.rsplit(".", 1)[1]:24} theme={themes.get(name) or app_theme}')
if missing:
    sys.exit('FAIL: no theme for ' + ', '.join(m.rsplit('.', 1)[1] for m in missing))
print('OK')
