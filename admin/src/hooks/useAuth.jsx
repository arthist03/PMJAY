import { useEffect, useState } from 'react';
import { auth, db, googleProvider } from '../firebase';
import { onAuthStateChanged, signInWithEmailAndPassword, signInWithPopup, signOut, deleteUser } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import toast from 'react-hot-toast';
import { AuthContext } from './authContext';

export const AuthProvider = ({ children }) => {
    const [user, setUser] = useState(null);
    const [loading, setLoading] = useState(true);
    const [isAdmin, setIsAdmin] = useState(false);

    useEffect(() => {
        if (!auth || !db) {
            console.error('Firebase is not configured. Add VITE_FIREBASE_* values to admin/.env');
            setLoading(false);
            return () => {};
        }

        let unsubscribe = () => {};

        try {
            unsubscribe = onAuthStateChanged(
                auth,
                async (currentUser) => {
                    setLoading(true);
                    if (currentUser) {
                        try {
                            const userDoc = await getDoc(doc(db, 'users', currentUser.uid));
                            if (userDoc.exists()) {
                                const userData = userDoc.data();
                                if (userData.role === 'admin' || userData.role === 'super_admin') {
                                    setUser({ ...currentUser, ...userData });
                                    setIsAdmin(true);
                                } else {
                                    await signOut(auth);
                                    setUser(null);
                                    setIsAdmin(false);
                                    toast.error('Access Denied: Admin privileges required.');
                                }
                            } else {
                                await signOut(auth);
                                setUser(null);
                                setIsAdmin(false);
                                toast.error('Access Denied: User profile not found.');
                            }
                        } catch (error) {
                            console.error('Error verifying admin status:', error);
                            setUser(null);
                            setIsAdmin(false);
                        }
                    } else {
                        setUser(null);
                        setIsAdmin(false);
                    }
                    setLoading(false);
                },
                (error) => {
                    console.error('Auth state listener error:', error);
                    setUser(null);
                    setIsAdmin(false);
                    setLoading(false);
                }
            );
        } catch (error) {
            console.error('Failed to initialize auth listener:', error);
            setUser(null);
            setIsAdmin(false);
            setLoading(false);
        }

        return () => unsubscribe();
    }, []);

    const login = async (email, password) => {
        if (!auth) {
            throw new Error('firebase-not-configured');
        }

        try {
            await signInWithEmailAndPassword(auth, email, password);
            // The onAuthStateChanged listener will handle the rest
            return true;
        } catch (error) {
            console.error("Login Error:", error);
            throw error;
        }
    };

    const loginWithGoogle = async () => {
        if (!auth || !db) {
            throw new Error('firebase-not-configured');
        }

        try {
            const result = await signInWithPopup(auth, googleProvider);
            const user = result.user;

            // Check if user has an admin profile
            const userDoc = await getDoc(doc(db, 'users', user.uid));

            if (userDoc.exists()) {
                const userData = userDoc.data();
                if (userData.role !== 'admin' && userData.role !== 'super_admin') {
                    // Sign out immediately and delete from auth if not authorized
                    await deleteUser(user);
                    await signOut(auth);
                    throw new Error('access-denied');
                }
            } else {
                // No profile found, delete from auth
                await deleteUser(user);
                await signOut(auth);
                throw new Error('profile-not-found');
            }

            return true;
        } catch (error) {
            console.error("Google Login Error:", error);
            throw error;
        }
    };

    const logout = async () => {
        try {
            await signOut(auth);
            toast.success('Logged out successfully');
        } catch (error) {
            console.error("Logout Error:", error);
            toast.error('Failed to logout');
        }
    };

    const value = {
        user,
        isAdmin,
        loading,
        login,
        loginWithGoogle,
        logout
    };

    return (
        <AuthContext.Provider value={value}>
            {children}
        </AuthContext.Provider>
    );
};
