    service cloud.firestore {
      match /databases/{database}/documents {
        match /users/{userId}/trips/{trip} {
          allow read, write: if request.auth != null && request.auth.uid == userId;
        }
      }
    }
    