#!/usr/bin/env node

// Firebase Admin SDK - Batch Upload Script
// Run: node seed_universities.js

const admin = require('firebase-admin');

// Initialize Firebase Admin (download service account key from Firebase Console)
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

const universities = [
    { id: 'ogu', name: 'Eskişehir Osmangazi Üniversitesi', domain: 'ogu.edu.tr', city: 'Eskişehir', type: 'Devlet', isActive: true },
    { id: 'ankara', name: 'Ankara Üniversitesi', domain: 'ankara.edu.tr', city: 'Ankara', type: 'Devlet', isActive: true },
    { id: 'anadolu', name: 'Anadolu Üniversitesi', domain: 'anadolu.edu.tr', city: 'Eskişehir', type: 'Devlet', isActive: true },
    { id: 'bogazici', name: 'Boğaziçi Üniversitesi', domain: 'boun.edu.tr', city: 'İstanbul', type: 'Devlet', isActive: true },
    { id: 'itu', name: 'İstanbul Teknik Üniversitesi', domain: 'itu.edu.tr', city: 'İstanbul', type: 'Devlet', isActive: true },
    { id: 'metu', name: 'Orta Doğu Teknik Üniversitesi', domain: 'metu.edu.tr', city: 'Ankara', type: 'Devlet', isActive: true },
    { id: 'hacettepe', name: 'Hacettepe Üniversitesi', domain: 'hacettepe.edu.tr', city: 'Ankara', type: 'Devlet', isActive: true },
    { id: 'gazi', name: 'Gazi Üniversitesi', domain: 'gazi.edu.tr', city: 'Ankara', type: 'Devlet', isActive: true },
    { id: 'ege', name: 'Ege Üniversitesi', domain: 'ege.edu.tr', city: 'İzmir', type: 'Devlet', isActive: true },
    { id: 'deu', name: 'Dokuz Eylül Üniversitesi', domain: 'deu.edu.tr', city: 'İzmir', type: 'Devlet', isActive: true },
];

async function seedUniversities() {
    console.log('🌱 Starting universities seeding...');

    const batch = db.batch();

    universities.forEach(university => {
        const docRef = db.collection('universities').doc(university.id);
        batch.set(docRef, {
            ...university,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    });

    await batch.commit();
    console.log(`✅ Successfully seeded ${universities.length} universities!`);
    process.exit(0);
}

seedUniversities().catch(err => {
    console.error('❌ Error:', err);
    process.exit(1);
});
