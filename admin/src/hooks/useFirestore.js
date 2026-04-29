import { useState, useEffect } from 'react';
import { db } from '../firebase';
import { collection, onSnapshot, query, orderBy, where, doc, updateDoc, addDoc, deleteDoc } from 'firebase/firestore';
import toast from 'react-hot-toast';

export const useCollection = (collectionName, constraints = []) => {
    const [data, setData] = useState([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);

    useEffect(() => {
        if (!collectionName) {
            setData([]);
            setLoading(false);
            return;
        }

        setLoading(true);
        const ref = collection(db, collectionName);
        const q = query(ref, ...constraints);

        const unsubscribe = onSnapshot(q, (snapshot) => {
            const results = [];
            snapshot.docs.forEach(doc => {
                results.push({ id: doc.id, ...doc.data() });
            });
            setData(results);
            setLoading(false);
            setError(null);
        }, (err) => {
            console.error(`Error fetching ${collectionName}:`, err);
            setError(err.message);
            setLoading(false);
            toast.error(`Failed to load ${collectionName}`);
        });

        return () => unsubscribe();
    }, [collectionName, JSON.stringify(constraints)]); // serialized constraints to avoid loops

    return { data, loading, error };
};

export const useFirestore = (collectionName) => {
    const updateDocument = async (id, updates) => {
        try {
            const docRef = doc(db, collectionName, id);
            await updateDoc(docRef, updates);
            return true;
        } catch (err) {
            console.error("Error updating document:", err);
            toast.error("Failed to update record");
            throw err;
        }
    };

    const addDocument = async (docData) => {
        try {
            const ref = collection(db, collectionName);
            await addDoc(ref, docData);
            return true;
        } catch (err) {
            console.error("Error adding document:", err);
            toast.error("Failed to add record");
            throw err;
        }
    };

    const deleteDocument = async (id) => {
        try {
            const docRef = doc(db, collectionName, id);
            await deleteDoc(docRef);
            return true;
        } catch (err) {
            console.error("Error deleting document:", err);
            toast.error("Failed to delete record");
            throw err;
        }
    };

    return { updateDocument, addDocument, deleteDocument };
};
