# BantaySinta
A Real-time Facial Recognition Security System for PUP Sto. Tomas

## Project structure

- `php/pages/` - web pages
- `php/includes/` - database and shared PHP components
- `public/css/` - stylesheets
- `public/assets/` - image assets
- `python/backend/` - Flask and face-processing services
- `python/models/` - YuNet model
- `python/data/known_faces/` - registered known-face images
- `storage/face_photos/` - student registration photos
- `database/` - PostgreSQL schema reference
- `scripts/` - environment setup scripts

## Run

Start the Python face server:

```bat
.venv\Scripts\python.exe python\backend\server.py
```

Open the PHP app through XAMPP at:

```text
http://localhost/BantaySinta/php/pages/login.php
```

Proposed By: atofe22, distinct, patrick-star and arkinetic