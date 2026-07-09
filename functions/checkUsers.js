const admin = require('firebase-admin');
admin.initializeApp();
const db = admin.firestore();

async function checkUsers() {
    const snapshot = await db.collection('users').get();
    snapshot.forEach(doc => {
        console.log(doc.id, Object.keys(doc.data()));
    });
}

checkUsers().catch(console.error);
