import requests
import urllib.parse
from flask import Flask, redirect, request, jsonify, session
from datetime import datetime, timedelta
from dotenv import load_dotenv as ld
import os

app = Flask(__name__)
app.secret_key = 'Secret_key_beat_sync'

ld()
CLIENT_ID = os.getenv('CLIENT_ID')
CLIENT_SECRET = os.getenv('CLIENT_SECRET')

REDIRECT_URI = 'http://localhost:5000/callback'

AUTH_URL = 'https://accounts.spotify.com/authorize'
TOKEN_URL = 'https://accounts.spotify.com/api/token'
API_BASE_URL = 'https://api.spotify.com/v1/'

@app.route('/')
def index():
    return "Hello world! <a href='/login'>Login with Spotify</a>"

@app.route('/login')
def login():
    scope = 'user-read-private user-read-email playlist-read-private playlist-read-collaborative'

    params = {
        'client_id': CLIENT_ID,
        'response_type': 'code',
        'redirect_uri': REDIRECT_URI,
        'scope': scope,
        'show_dialog': 'true'  # O P T I O N A L !
    }

    auth_url = f"{AUTH_URL}?{urllib.parse.urlencode(params)}"
    return redirect(auth_url)

@app.route('/callback')
def callback():
    if 'error' in request.args:
        return jsonify({"error": request.args['error']})

    if 'code' in request.args:
        req_body = {
            'code': request.args['code'],
            'grant_type': 'authorization_code',
            'redirect_uri': REDIRECT_URI,
            'client_id': CLIENT_ID,
            'client_secret': CLIENT_SECRET
        }

        response = requests.post(TOKEN_URL, data=req_body)

        if response.status_code != 200:
            print("Error during token exchange:", response.text)
            return jsonify({"error": "Token exchange failed"}), response.status_code

        token_info = response.json()

        session['access_token'] = token_info['access_token']
        session['refresh_token'] = token_info['refresh_token']
        session['expires_at'] = datetime.now().timestamp() + token_info['expires_in']

        return redirect('/playlists')

@app.route('/playlists')
def playlists():
    if 'access_token' not in session:
        return redirect('/login')

    if datetime.now().timestamp() > session['expires_at']:
        return redirect('/refresh-token')

    headers = {
        'Authorization': f"Bearer {session['access_token']}"
    }

    # Fetch all playlists
    response = requests.get(API_BASE_URL + 'me/playlists', headers=headers)
    
    if response.status_code != 200:
        print("Error fetching playlists:", response.text)
        return jsonify({"error": response.json()}), response.status_code

    playlists_data = response.json()
    playlists = playlists_data.get('items', [])
    
    if not playlists:
        return "No playlists found for this user."

# CONDITION
    if len(playlists) > 1:
        playlist_options = "".join(
            f"<li><a href='/playlist/{playlist['id']}'>{playlist['name']}</a></li>"
            for playlist in playlists
        )
        return f"<h1>Select a Playlist</h1><ul>{playlist_options}</ul>"

    # If the user has only one playlist, directly fetch its details
    return redirect(f"/playlist/{playlists[0]['id']}")

@app.route('/playlist/<playlist_id>')
def playlist_details(playlist_id):
    if 'access_token' not in session:
        return redirect('/login')

    if datetime.now().timestamp() > session['expires_at']:
        return redirect('/refresh-token')

    headers = {
        'Authorization': f"Bearer {session['access_token']}"
    }

    # Fetch details for the specific playlist
    response = requests.get(f"{API_BASE_URL}playlists/{playlist_id}", headers=headers)
    
    if response.status_code != 200:
        print("Error fetching playlist details:", response.text)
        return jsonify({"error": response.json()}), response.status_code

    playlist = response.json()

    # EXTRACT(ADD OR DELETE THINGS U WANNA SEE)
    tracks = playlist.get('tracks', {}).get('items', [])
    songs = [
        {
            "song": track['track']['name'],
            "artist": ", ".join(artist['name'] for artist in track['track']['artists']),
            "duration": track['track']['duration_ms']//1000,
            "track_uri": track['track']['uri']
        }
        for track in tracks if track.get('track')
    ]

    return jsonify(songs)

@app.route('/refresh-token')
def refresh_token():
    if 'refresh_token' not in session:
        return redirect('/login')

    req_body = {
        'grant_type': 'refresh_token',
        'refresh_token': session['refresh_token'],
        'client_id': CLIENT_ID,
        'client_secret': CLIENT_SECRET
    }

    response = requests.post(TOKEN_URL, data=req_body)

    if response.status_code != 200:
        print("Error refreshing token:", response.text)
        return jsonify({"error": "Failed to refresh token"}), response.status_code

    new_token_info = response.json()
    session['access_token'] = new_token_info['access_token']
    session['expires_at'] = datetime.now().timestamp() + new_token_info.get('expires_in', 3600)

    return redirect('/playlists')

if __name__ == '__main__':
    app.run(host='0.0.0.0', debug=True)