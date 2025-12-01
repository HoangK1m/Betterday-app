const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// Hàm này tự động chạy khi một document trong collection 'users' bị xóa
exports.deleteUserAuth = functions.firestore
    .document('users/{userID}')
    .onDelete((snap, context) => {
        const userID = context.params.userID;
        // Xóa luôn tài khoản trong Authentication
        return admin.auth().deleteUser(userID)
            .then(() => console.log('Deleted user auth:', userID))
            .catch((error) => console.error('Error deleting auth:', error));
    });