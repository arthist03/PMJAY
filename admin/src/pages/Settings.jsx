import { useState, useMemo } from 'react';
import { Mail, Shield, UserPlus, Trash2 } from 'lucide-react';
import toast from 'react-hot-toast';
import Layout from '../components/Layout';
import { useAuth } from '../hooks/authContext';
import { useCollection, useFirestore } from '../hooks/useFirestore';
import { collection, query, where, getDocs, updateDoc, doc } from 'firebase/firestore';
import { db } from '../firebase'; // Need direct db access for "Add Admin" query
import '../styles/global.css';

const Settings = () => {
    // Current logged in admin
    const { user: currentUser } = useAuth();

    // Fetch all admins
    const { data: users } = useCollection('users');
    const { updateDocument } = useFirestore('users');
    const { data: feedback } = useCollection('feedback');

    const admins = useMemo(() => users.filter(u => u.role === 'admin'), [users]);

    const [newAdminEmail, setNewAdminEmail] = useState('');
    const [addingAdmin, setAddingAdmin] = useState(false);

    const handleAddAdmin = async (e) => {
        e.preventDefault();
        if (!newAdminEmail) return;

        setAddingAdmin(true);
        try {
            // Find user by email
            const q = query(collection(db, 'users'), where('email', '==', newAdminEmail));
            const querySnapshot = await getDocs(q);

            if (querySnapshot.empty) {
                toast.error("User not found with this email.");
            } else {
                const userDoc = querySnapshot.docs[0];
                const userData = userDoc.data();

                if (userData.role === 'admin') {
                    toast.error("User is already an admin.");
                } else {
                    await updateDoc(doc(db, 'users', userDoc.id), { role: 'admin' });
                    toast.success("Admin access granted successfully!");
                    setNewAdminEmail('');
                }
            }
        } catch (error) {
            console.error("Error adding admin:", error);
            toast.error("Failed to add admin.");
        } finally {
            setAddingAdmin(false);
        }
    };

    const handleRemoveAdmin = async (adminId) => {
        if (!window.confirm("Are you sure you want to remove admin access from this user?")) return;

        try {
            await updateDocument(adminId, { role: 'user' });
            toast.success("Admin access removed.");
        } catch {
            toast.error("Failed to remove admin.");
        }
    };

    return (
        <>
            <Layout>
                <h1>Settings</h1>

                <div className="settings-grid">
                    {/* Admin Profile */}
                    <div className="card">
                        <h2>Your Profile</h2>
                        <div className="profile-info">
                            <div className="avatar-placeholder">
                                {(currentUser?.fullName || currentUser?.email)?.charAt(0).toUpperCase()}
                            </div>
                            <div>
                                <p className="profile-email">{currentUser?.fullName || currentUser?.email}</p>
                                <span className="badge-admin">
                                    {currentUser?.role === 'super_admin' ? 'Super Admin' : 'Admin'}
                                </span>
                            </div>
                        </div>
                    </div>

                    {/* App Info */}
                    <div className="card">
                        <h2>App Information</h2>
                        <div className="info-list">
                            <div className="info-item">
                                <span className="label">App Version</span>
                                <span className="value">MediPackages v1.0.0</span>
                            </div>
                            <div className="info-item">
                                <span className="label">Total Users</span>
                                <span className="value">{users.length}</span>
                            </div>
                            <div className="info-item">
                                <span className="label">Total Feedback</span>
                                <span className="value">{feedback.length}</span>
                            </div>
                        </div>
                    </div>
                </div>

                {/* Admin Management */}
                <div className="card" style={{ marginTop: '2rem' }}>
                    <h2>Admin Management</h2>
                    <p className="subtitle">Manage who has access to this dashboard.</p>

                    {currentUser?.role === 'super_admin' ? (
                        <div className="admin-management">
                            <div className="add-admin-section">
                                <h3>Add New Admin</h3>
                                <form onSubmit={handleAddAdmin} className="add-admin-form">
                                    <div className="input-wrapper">
                                        <Mail size={18} className="input-icon" />
                                        <input
                                            type="email"
                                            placeholder="Enter user email address"
                                            value={newAdminEmail}
                                            onChange={(e) => setNewAdminEmail(e.target.value)}
                                            required
                                        />
                                    </div>
                                    <button type="submit" className="btn btn-primary" disabled={addingAdmin}>
                                        <UserPlus size={18} style={{ marginRight: 8 }} />
                                        {addingAdmin ? 'Adding...' : 'Grant Access'}
                                    </button>
                                </form>
                            </div>

                            <div className="current-admins-section">
                                <h3>Current Admins</h3>
                                <div className="admin-list">
                                    {admins.map(admin => (
                                        <div key={admin.id} className="admin-item">
                                            <div className="admin-item-info">
                                                <Shield size={18} color="#0080FF" />
                                                <div style={{ display: 'flex', flexDirection: 'column' }}>
                                                    <span style={{ fontWeight: 500 }}>{admin.fullName || 'No Name Provided'}</span>
                                                    <span style={{ fontSize: '0.8rem', color: 'var(--text-secondary)' }}>{admin.email}</span>
                                                </div>
                                                {currentUser?.uid === admin.id && <span className="badge-you">(You)</span>}
                                            </div>
                                            {currentUser?.uid !== admin.id && (
                                                <button
                                                    className="btn-icon-danger"
                                                    onClick={() => handleRemoveAdmin(admin.id)}
                                                    title="Remove Admin Access"
                                                >
                                                    <Trash2 size={18} />
                                                </button>
                                            )}
                                        </div>
                                    ))}
                                </div>
                            </div>
                        </div>
                    ) : (
                        <div className="restricted-access-message" style={{ marginTop: '1.5rem', padding: '1rem', backgroundColor: 'var(--bg-surface-hover)', borderRadius: '8px', color: 'var(--text-secondary)', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                            <Shield size={20} />
                            <span>Only Super Admins can add or remove other admins.</span>
                        </div>
                    )}
                </div>
            </Layout>

            <style>{`
                .settings-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
                    gap: var(--spacing-lg);
                    margin-top: var(--spacing-lg);
                }

                .profile-info {
                    display: flex;
                    align-items: center;
                    gap: var(--spacing-md);
                    margin-top: var(--spacing-md);
                }

                .avatar-placeholder {
                    width: 64px;
                    height: 64px;
                    background-color: #E0F2FE;
                    color: var(--primary-blue);
                    border-radius: 50%;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    font-size: 1.5rem;
                    font-weight: 700;
                }

                .profile-email {
                    font-weight: 600;
                    margin-bottom: 4px;
                    font-size: 1.1rem;
                }

                .badge-admin {
                    background-color: var(--primary-blue);
                    color: white;
                    padding: 2px 8px;
                    border-radius: 4px;
                    font-size: 0.75rem;
                    font-weight: 600;
                    text-transform: uppercase;
                }

                .info-list {
                    margin-top: var(--spacing-md);
                    display: flex;
                    flex-direction: column;
                    gap: var(--spacing-sm);
                }

                .info-item {
                    display: flex;
                    justify-content: space-between;
                    padding-bottom: var(--spacing-sm);
                    border-bottom: 1px solid var(--border-color);
                }

                .info-item:last-child {
                    border-bottom: none;
                }

                .info-item .label {
                    color: var(--text-secondary);
                }

                .info-item .value {
                    font-weight: 600;
                }

                .admin-management {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
                    gap: var(--spacing-xl);
                    margin-top: var(--spacing-lg);
                }

                .add-admin-form {
                    display: flex;
                    gap: var(--spacing-sm);
                    margin-top: var(--spacing-md);
                }

                .input-wrapper {
                    position: relative;
                    flex: 1;
                }

                .input-wrapper input {
                    width: 100%;
                    padding: 0.6rem 0.6rem 0.6rem 2.2rem;
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    background: var(--bg-surface-hover);
                    color: var(--text-main);
                }

                .input-icon {
                    position: absolute;
                    left: 10px;
                    top: 50%;
                    transform: translateY(-50%);
                    color: var(--text-secondary);
                }

                .admin-list {
                    margin-top: var(--spacing-md);
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    overflow: hidden;
                }

                .admin-item {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding: var(--spacing-md);
                    border-bottom: 1px solid var(--border-color);
                    background: var(--bg-surface-hover);
                }

                .admin-item:last-child {
                    border-bottom: none;
                }

                .admin-item-info {
                    display: flex;
                    align-items: center;
                    gap: var(--spacing-sm);
                }

                .badge-you {
                    background-color: var(--sidebar-hover);
                    color: var(--text-secondary);
                    padding: 2px 6px;
                    border-radius: 4px;
                    font-size: 0.75rem;
                }

                .btn-icon-danger {
                    background: none;
                    border: none;
                    color: var(--red);
                    padding: 4px;
                    border-radius: 4px;
                    cursor: pointer;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    transition: all 0.2s;
                }

                .btn-icon-danger:hover {
                    background-color: rgba(239, 68, 68, 0.1);
                }
            `}</style>
        </>
    );
};

export default Settings;
