import { useState, useMemo } from 'react';
import { Search, Download, Edit2, Eye, UserX, UserCheck, Filter, Send } from 'lucide-react';
import { format } from 'date-fns';
import toast from 'react-hot-toast';
import Sidebar from '../components/Sidebar';
import Layout from '../components/Layout';
import DataTable from '../components/DataTable';
import Badge from '../components/Badge';
import Modal from '../components/Modal';
import { useCollection, useFirestore } from '../hooks/useFirestore';
import { useExport } from '../hooks/useExport';
import { useAuth } from '../hooks/authContext';
import { getFcmAccessToken } from '../utils/fcmAuth';
import '../styles/global.css';

const Users = () => {
    const { user: currentUser } = useAuth();
    const { data: users, loading } = useCollection('users');
    const { updateDocument } = useFirestore('users');
    const { exportToExcel } = useExport();

    const [searchTerm, setSearchTerm] = useState('');
    const [deptFilter, setDeptFilter] = useState('');
    const [posFilter, setPosFilter] = useState('');
    const [statusFilter, setStatusFilter] = useState('');

    const [viewUser, setViewUser] = useState(null);
    const [editUser, setEditUser] = useState(null);
    const [isEditModalOpen, setIsEditModalOpen] = useState(false);
    const [isViewModalOpen, setIsViewModalOpen] = useState(false);
    
    // Push Notification State
    const [isPushModalOpen, setIsPushModalOpen] = useState(false);
    const [pushTargetType, setPushTargetType] = useState('all'); // 'all' | 'selected' | 'individual'
    const [pushTargetIds, setPushTargetIds] = useState([]);
    const [pushUserSearch, setPushUserSearch] = useState('');
    const [pushUser, setPushUser] = useState(null);
    const [pushTitle, setPushTitle] = useState('');
    const [pushBody, setPushBody] = useState('');
    const [isPushing, setIsPushing] = useState(false);

    const [confirmDialog, setConfirmDialog] = useState(null); // { message, onConfirm, type }

    // Extract unique departments and positions for dropdowns
    const departments = useMemo(() => [...new Set(users.map(u => u.department).filter(Boolean))], [users]);
    const positions = useMemo(() => [...new Set(users.map(u => u.position).filter(p => Boolean(p) && p !== 'Admin'))], [users]);

    // Filtering logic
    const filteredUsers = useMemo(() => {
        return users.filter(user => {
            // Hide Super Admin
            if (user.role === 'super_admin') return false;

            const matchesSearch = (
                (user.fullName || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
                (user.email || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
                (user.department || '').toLowerCase().includes(searchTerm.toLowerCase())
            );
            const matchesDept = deptFilter ? user.department === deptFilter : true;
            const matchesPos = posFilter ? user.position === posFilter : true;
            const matchesStatus = statusFilter
                ? (statusFilter === 'active' ? user.isActive !== false : user.isActive === false)
                : true;

            return matchesSearch && matchesDept && matchesPos && matchesStatus;
        });
    }, [users, searchTerm, deptFilter, posFilter, statusFilter]);

    // Push Modal Filtering logic
    const activePushUsers = useMemo(() => {
        return users.filter(u => u.isActive !== false && u.role !== 'super_admin');
    }, [users]);

    const filteredPushUsers = useMemo(() => {
        if (!pushUserSearch.trim()) return activePushUsers;
        const q = pushUserSearch.toLowerCase();
        return activePushUsers.filter(u =>
            (u.fullName || '').toLowerCase().includes(q) ||
            (u.email || '').toLowerCase().includes(q)
        );
    }, [activePushUsers, pushUserSearch]);

    const togglePushUser = (uid) => {
        setPushTargetIds(prev => prev.includes(uid) ? prev.filter(id => id !== uid) : [...prev, uid]);
    };

    const handleExport = async () => {
        const exportData = filteredUsers.map(u => ({
            Name: u.fullName,
            Email: u.email,
            Department: u.department,
            Position: u.position,
            Experience: u.yearsOfExperience || u.experience,
            LastLogin: (u.lastLogin && typeof u.lastLogin.toDate === 'function') ? format(u.lastLogin.toDate(), "dd MMM yyyy, h:mm a") : '-',
            Status: u.isActive !== false ? 'Active' : 'Deactivated'
        }));
        await exportToExcel(exportData, `MediPackages_Users_${format(new Date(), 'yyyy-MM-dd')}`);
    };

    const handleEditSave = async (e) => {
        e.preventDefault();
        try {
            const updates = {
                fullName: editUser.fullName,
                department: editUser.department,
                position: editUser.position,
                yearsOfExperience: editUser.yearsOfExperience || editUser.experience
            };

            // Only Super Admin can update roles
            if (currentUser && currentUser.role === 'super_admin') {
                updates.role = editUser.role;
            }

            await updateDocument(editUser.id, updates);
            toast.success("User updated successfully");
            setIsEditModalOpen(false);
        } catch (error) {
            // Error handled in hook
        }
    };

    const toggleStatus = async (user) => {
        const newStatus = user.isActive === false ? true : false; // Default to true if undefined
        const action = newStatus ? "Activate" : "Deactivate";

        // We can use a custom ConfirmDialog, but for now using browser confirm or simple built-in state
        if (!window.confirm(`Are you sure you want to ${action.toLowerCase()} ${user.fullName}?`)) return;

        try {
            await updateDocument(user.id, { isActive: newStatus });
            toast.success(`User ${action}d successfully`);
        } catch (error) {
            // Error handled
        }
    };

    const handleSendPush = async (e) => {
        e.preventDefault();
        
        let targetUsers = [];
        if (pushTargetType === 'selected') {
            targetUsers = users.filter(u => pushTargetIds.includes(u.id) && u.fcmToken);
            if (targetUsers.length === 0) {
                toast.error("Please explicitly select at least one user to broadcast to.");
                return;
            }
        } else {
            targetUsers = users.filter(u => u.fcmToken && u.isActive !== false);
            if (targetUsers.length === 0) {
                toast.error("No active users have a registered Push Token.");
                return;
            }
        }

        const saKey = import.meta.env.VITE_FIREBASE_SERVICE_ACCOUNT;
        if (!saKey) {
            toast.error("VITE_FIREBASE_SERVICE_ACCOUNT is missing in environment.");
            return;
        }

        setIsPushing(true);
        const toastId = toast.loading(`Authenticating & Sending to ${targetUsers.length} user(s)...`);

        try {
            // Generate OAuth Access Token client-side using native Web Crypto API
            const { token: accessToken, projectId } = await getFcmAccessToken(saKey);

            // Send HTTP v1 requests concurrently with Promise.allSettled
            const fetchPromises = targetUsers.map(user => {
                const personalizedTitle = pushTitle.replace(/{{name}}/g, user.fullName?.split(' ')[0] || 'User');
                const personalizedBody = pushBody.replace(/{{name}}/g, user.fullName?.split(' ')[0] || 'User');

                return fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                        'Authorization': `Bearer ${accessToken}`
                    },
                    body: JSON.stringify({
                        message: {
                            token: user.fcmToken,
                            notification: {
                                title: personalizedTitle,
                                body: personalizedBody,
                            },
                            android: {
                                notification: {
                                    icon: "not_icon",
                                    color: "#0052D4"
                                }
                            },
                            apns: {
                                payload: {
                                    aps: {
                                        sound: "default"
                                    }
                                }
                            },
                            data: {
                                click_action: "FLUTTER_NOTIFICATION_CLICK"
                            }
                        }
                    })
                });
            });

            const results = await Promise.allSettled(fetchPromises);
            const successful = results.filter(r => r.status === 'fulfilled' && r.value.ok).length;
            
            if (successful === 0) {
                toast.error("All push notifications failed. Check Server Key.", { id: toastId });
            } else {
                toast.success(`Push Complete: ${successful}/${targetUsers.length} sent!`, { id: toastId });
                setIsPushModalOpen(false);
                setPushTitle('');
                setPushBody('');
            }
        } catch (error) {
            console.error(error);
            toast.error("Critical error while sending: " + error.message, { id: toastId });
        } finally {
            setIsPushing(false);
        }
    };

    const columns = [
        { header: '#', width: '50px', render: (_, index) => index + 1 },
        { header: 'Name', accessor: 'fullName', render: (row) => <div className="font-medium">{row.fullName || 'N/A'}</div> },
        { header: 'Department', accessor: 'department' },
        { header: 'Position', accessor: 'position' },
        { header: 'Experience', accessor: 'yearsOfExperience', render: (row) => (row.yearsOfExperience || row.experience) ? `${row.yearsOfExperience || row.experience} Years` : '-' },
        { header: 'Last Login', accessor: 'lastLogin', render: (row) => (row.lastLogin && typeof row.lastLogin.toDate === 'function') ? format(row.lastLogin.toDate(), "dd MMM, h:mm a") : '-' },
        {
            header: 'Status', accessor: 'isActive', render: (row) => (
                <Badge
                    type={row.isActive !== false ? 'success' : 'error'}
                    text={row.isActive !== false ? 'Active' : 'Deactivated'}
                />
            )
        },
        {
            header: 'Actions', width: '150px', render: (row) => (
                <div className="action-buttons">
                    <button className="icon-btn" onClick={() => { setViewUser(row); setIsViewModalOpen(true); }}><Eye size={16} /></button>
                    <button className="icon-btn" onClick={() => { setEditUser(row); setIsEditModalOpen(true); }}><Edit2 size={16} /></button>
                    <button
                        className={`icon-btn ${row.isActive !== false ? 'text-red' : 'text-green'}`}
                        onClick={() => toggleStatus(row)}
                        title={row.isActive !== false ? "Deactivate" : "Activate"}
                    >
                        {row.isActive !== false ? <UserX size={16} /> : <UserCheck size={16} />}
                    </button>
                </div>
            )
        }
    ];

    return (
        <Layout>
            <div className="page-header">
                <h1>Users Management</h1>
                <div style={{ display: 'flex', gap: '12px' }}>
                    {currentUser && currentUser.role === 'super_admin' && (
                        <button className="btn" style={{ background: 'linear-gradient(135deg, #6366F1, #4F46E5)', color: 'white' }} onClick={() => {
                            setPushTargetType('all');
                            setPushTargetIds([]);
                            setPushUserSearch('');
                            setPushUser(null);
                            setPushTitle('');
                            setPushBody('');
                            setIsPushModalOpen(true);
                        }}>
                            <Send size={16} style={{ marginRight: '8px' }} /> Broadcast Push
                        </button>
                    )}
                    <button className="btn btn-success" onClick={handleExport}>
                        <Download size={16} style={{ marginRight: '8px' }} /> Export Excel
                    </button>
                </div>
            </div>

            <div className="toolbar">
                <div className="search-box">
                    <Search size={18} className="search-icon" />
                    <input
                        type="text"
                        placeholder="Search by name, email, or department..."
                        value={searchTerm}
                        onChange={(e) => setSearchTerm(e.target.value)}
                    />
                </div>

                <div className="filters">
                    <select value={deptFilter} onChange={(e) => setDeptFilter(e.target.value)}>
                        <option value="">All Departments</option>
                        {departments.map(d => <option key={d} value={d}>{d}</option>)}
                    </select>

                    <select value={posFilter} onChange={(e) => setPosFilter(e.target.value)}>
                        <option value="">All Positions</option>
                        {positions.map(p => <option key={p} value={p}>{p}</option>)}
                    </select>

                    <select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
                        <option value="">All Status</option>
                        <option value="active">Active</option>
                        <option value="deactivated">Deactivated</option>
                    </select>
                </div>
            </div>

            <div className="card">
                <DataTable columns={columns} data={filteredUsers} />
                {loading && <div style={{ padding: '1rem' }}><p>Loading...</p></div>}
            </div>

            {/* View Modal */}
            <Modal isOpen={isViewModalOpen} onClose={() => setIsViewModalOpen(false)} title="User Details">
                {viewUser && (
                    <div className="user-details-grid">
                        <div className="detail-item">
                            <label>Full Name</label>
                            <p>{viewUser.fullName}</p>
                        </div>
                        <div className="detail-item">
                            <label>Department</label>
                            <p>{viewUser.department}</p>
                        </div>
                        <div className="detail-item">
                            <label>Position</label>
                            <p>{viewUser.position}</p>
                        </div>
                        <div className="detail-item">
                            <label>Experience</label>
                            <p>{(viewUser.yearsOfExperience || viewUser.experience) ? `${viewUser.yearsOfExperience || viewUser.experience} Years` : '-'}</p>
                        </div>
                        <div className="detail-item">
                            <label>Role</label>
                            <p className="badge-role">{viewUser.role || 'User'}</p>
                        </div>
                        <div className="detail-item">
                            <label>Status</label>
                            <p>{viewUser.isActive !== false ? 'Active' : 'Deactivated'}</p>
                        </div>
                        <div className="detail-item">
                            <label>Date Joined</label>
                            <p>{(viewUser.createdAt && typeof viewUser.createdAt.toDate === 'function') ? format(viewUser.createdAt.toDate(), 'PPP') : '-'}</p>
                        </div>
                    </div>
                )}
            </Modal>

            {/* Edit Modal */}
            <Modal isOpen={isEditModalOpen} onClose={() => setIsEditModalOpen(false)} title="Edit User">
                {editUser && (
                    <form onSubmit={handleEditSave} className="edit-form-modern">
                        <div className="form-grid">
                            <div className="form-group full-width">
                                <label>Full Name</label>
                                <input type="text" value={editUser.fullName || ''} onChange={(e) => setEditUser({ ...editUser, fullName: e.target.value })} className="form-input-modern" />
                            </div>
                            <div className="form-group">
                                <label>Department</label>
                                <select value={editUser.department || ''} onChange={(e) => setEditUser({ ...editUser, department: e.target.value })} className="form-input-modern">
                                    <option value="">Select Department</option>
                                    {departments.map(d => <option key={d} value={d}>{d}</option>)}
                                </select>
                            </div>
                            <div className="form-group">
                                <label>Position</label>
                                <select value={editUser.position || ''} onChange={(e) => setEditUser({ ...editUser, position: e.target.value })} className="form-input-modern">
                                    <option value="">Select Position</option>
                                    {positions.map(p => <option key={p} value={p}>{p}</option>)}
                                </select>
                            </div>
                            <div className="form-group">
                                <label>Experience (Years)</label>
                                <input type="number" value={editUser.yearsOfExperience || editUser.experience || ''} onChange={(e) => setEditUser({ ...editUser, yearsOfExperience: e.target.value })} className="form-input-modern" />
                            </div>

                            {/* Role Editing - Super Admin Only */}
                            <div className="form-group">
                                <label>Role</label>
                                {currentUser && currentUser.role === 'super_admin' ? (
                                    <select
                                        value={editUser.role || 'user'}
                                        onChange={(e) => setEditUser({ ...editUser, role: e.target.value })}
                                        className="form-input-modern"
                                    >
                                        <option value="user">User</option>
                                        <option value="admin">Admin</option>
                                    </select>
                                ) : (
                                    <div className="form-input-modern readonly" style={{ backgroundColor: '#f3f4f6', color: '#6b7280' }}>
                                        {editUser.role === 'admin' ? 'Admin' : 'User'}
                                        <span style={{ marginLeft: '8px', fontSize: '0.75rem', color: '#ef4444' }}>(Only Super Admin can change roles)</span>
                                    </div>
                                )}
                            </div>
                        </div>
                        <div className="modal-actions-modern">
                            <button type="button" className="btn btn-secondary" onClick={() => setIsEditModalOpen(false)}>Cancel</button>
                            <button type="submit" className="btn btn-primary">Save Changes</button>
                        </div>
                    </form>
                )}
            </Modal>

            {/* Push Notification Modal (Super Admin Only) */}
            {currentUser && currentUser.role === 'super_admin' && (
                <Modal isOpen={isPushModalOpen} onClose={() => setIsPushModalOpen(false)} title="Broadcast Push">
                    <form onSubmit={handleSendPush} className="edit-form-modern">
                        
                        {(pushTargetType === 'all' || pushTargetType === 'selected') && (
                            <div className="targeting-section">
                                <label style={{ fontSize: '0.875rem', fontWeight: 600, marginBottom: '0.5rem', display: 'block' }}>Target Audience</label>
                                <div className="target-options" style={{ display: 'flex', gap: '1rem', marginBottom: '1rem' }}>
                                    <label className={`target-option ${pushTargetType === 'all' ? 'active' : ''}`} style={{ flex: 1, padding: '0.75rem', border: '1px solid var(--border-color)', borderRadius: '8px', cursor: 'pointer', background: pushTargetType === 'all' ? '#EFF6FF' : 'white', borderColor: pushTargetType === 'all' ? '#3B82F6' : 'var(--border-color)' }}>
                                        <input type="radio" value="all" checked={pushTargetType === 'all'} onChange={() => setPushTargetType('all')} hidden />
                                        <div style={{ fontWeight: 600 }}>📢 All Active Users</div>
                                        <div style={{ fontSize: '0.75rem', color: 'var(--text-secondary)' }}>Send to {activePushUsers.length} users</div>
                                    </label>
                                    <label className={`target-option ${pushTargetType === 'selected' ? 'active' : ''}`} style={{ flex: 1, padding: '0.75rem', border: '1px solid var(--border-color)', borderRadius: '8px', cursor: 'pointer', background: pushTargetType === 'selected' ? '#EFF6FF' : 'white', borderColor: pushTargetType === 'selected' ? '#3B82F6' : 'var(--border-color)' }}>
                                        <input type="radio" value="selected" checked={pushTargetType === 'selected'} onChange={() => setPushTargetType('selected')} hidden />
                                        <div style={{ fontWeight: 600 }}>🎯 Selected Users</div>
                                        <div style={{ fontSize: '0.75rem', color: 'var(--text-secondary)' }}>Choose specific users</div>
                                    </label>
                                </div>

                                {pushTargetType === 'selected' && (
                                    <div className="user-selector" style={{ border: '1px solid var(--border-color)', borderRadius: '8px', overflow: 'hidden', marginBottom: '1rem' }}>
                                        <div style={{ padding: '8px', background: '#F8FAFC', borderBottom: '1px solid var(--border-color)', display: 'flex', gap: '8px', alignItems: 'center' }}>
                                            <Search size={14} color="#64748B"/>
                                            <input 
                                                type="text" 
                                                placeholder="Search to select..." 
                                                value={pushUserSearch} 
                                                onChange={e => setPushUserSearch(e.target.value)}
                                                style={{ border: 'none', background: 'transparent', flex: 1, fontSize: '0.85rem', outline: 'none' }}
                                            />
                                            <span style={{ fontSize: '0.75rem', fontWeight: 600, color: '#3B82F6' }}>{pushTargetIds.length} Selected</span>
                                        </div>
                                        <div style={{ maxHeight: '180px', overflowY: 'auto', background: 'white' }}>
                                            {filteredPushUsers.map(user => (
                                                <label key={user.id} style={{ display: 'flex', alignItems: 'center', gap: '8px', padding: '8px 12px', borderBottom: '1px solid #f1f5f9', cursor: 'pointer', background: pushTargetIds.includes(user.id) ? '#F8FAFC' : 'white', opacity: user.fcmToken ? 1 : 0.6 }}>
                                                    <input type="checkbox" checked={pushTargetIds.includes(user.id)} onChange={() => togglePushUser(user.id)} />
                                                    <div style={{ display: 'flex', flexDirection: 'column', flex: 1 }}>
                                                        <span style={{ fontSize: '0.85rem', fontWeight: 600 }}>{user.fullName} {user.department ? `(${user.department})` : ''}</span>
                                                        <span style={{ fontSize: '0.75rem', color: '#64748B' }}>{user.email}</span>
                                                    </div>
                                                    {!user.fcmToken && (
                                                        <span style={{ fontSize: '0.7rem', color: '#EF4444', fontWeight: 600, background: '#FEF2F2', padding: '2px 6px', borderRadius: '4px' }}>
                                                            No Device
                                                        </span>
                                                    )}
                                                </label>
                                            ))}
                                            {filteredPushUsers.length === 0 && <div style={{ padding: '12px', fontSize: '0.85rem', color: '#64748B', textAlign: 'center' }}>No users match search.</div>}
                                        </div>
                                    </div>
                                )}

                                <div className="detail-item" style={{ marginBottom: '1rem', background: '#F8FAFC', padding: '12px', borderRadius: '8px', border: '1px solid #E2E8F0' }}>
                                    <p style={{ fontSize: '0.8rem', color: '#475569', margin: 0 }}>
                                        Use <code style={{ background: '#DBEAFE', padding: '2px 6px', borderRadius: '4px', color: '#1E3A8A' }}>{`{{name}}`}</code> in the title or body to insert each user's personalized first name.
                                    </p>
                                </div>
                            </div>
                        )}

                        <div className="form-group">
                            <label>Message Title</label>
                            <input
                                type="text"
                                value={pushTitle}
                                onChange={(e) => setPushTitle(e.target.value)}
                                placeholder="e.g. Special Offer for {{name}}!"
                                className="form-input-modern"
                                required
                                maxLength={50}
                            />
                        </div>

                        <div className="form-group">
                            <label>Message Body</label>
                            <textarea
                                value={pushBody}
                                onChange={(e) => setPushBody(e.target.value)}
                                placeholder="Hi {{name}}, check out our newest updates..."
                                className="form-input-modern"
                                rows={4}
                                required
                                maxLength={250}
                            />
                        </div>

                        <div className="modal-actions-modern">
                            <button type="button" className="btn btn-secondary" onClick={() => setIsPushModalOpen(false)} disabled={isPushing}>Cancel</button>
                            <button type="submit" className="btn btn-primary" disabled={isPushing || (pushTargetType === 'all' && activePushUsers.length === 0) || (pushTargetType === 'selected' && pushTargetIds.length === 0)}>
                                {isPushing ? 'Processing...' : 'Broadcast Now'} <Send size={16} style={{ marginLeft: 6 }} />
                            </button>
                        </div>
                    </form>
                </Modal>
            )}

            <style>{`
        .page-header {
           display: flex;
           justify-content: space-between;
           align-items: center;
           margin-bottom: var(--spacing-lg);
        }

        .toolbar {
           background: white;
           padding: var(--spacing-md);
           border-radius: var(--radius-lg);
           box-shadow: var(--shadow-sm);
           margin-bottom: var(--spacing-lg);
           display: flex;
           flex-wrap: wrap;
           gap: var(--spacing-md);
           align-items: center;
        }

        .search-box {
           flex: 1;
           min-width: 250px;
           position: relative;
        }

        .search-icon {
           position: absolute;
           left: 10px;
           top: 50%;
           transform: translateY(-50%);
           color: var(--text-secondary);
        }

        .search-box input {
           width: 100%;
           padding: 0.5rem 0.5rem 0.5rem 2.5rem;
           border: 1px solid var(--border-color);
           border-radius: var(--radius-md);
           font-size: 0.875rem;
        }

        .filters {
           display: flex;
           gap: var(--spacing-sm);
           flex-wrap: wrap;
        }

        .filters select {
           padding: 0.5rem;
           border: 1px solid var(--border-color);
           border-radius: var(--radius-md);
           background: white;
           font-size: 0.875rem;
           color: var(--text-main);
        }

        .action-buttons {
           display: flex;
           gap: 8px;
        }

        .icon-btn {
           background: none;
           border: none;
           padding: 4px;
           border-radius: 4px;
           color: var(--text-secondary);
           transition: color 0.2s;
        }

        .icon-btn:hover {
           color: var(--primary-blue);
           background-color: #F1F5F9;
        }

        .text-red { color: var(--red); }
        .text-green { color: var(--green); }
        .text-red:hover { color: #b91c1c; }
        .text-green:hover { color: #15803d; }

        .user-details-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 1.5rem;
        }
        
        .detail-item {
            display: flex;
            flex-direction: column;
            gap: 0.25rem;
        }

        .detail-item label {
            font-size: 0.75rem;
            text-transform: uppercase;
            color: var(--text-secondary);
            font-weight: 700;
        }

        .detail-item p {
            font-size: 1rem;
            color: var(--text-main);
            font-weight: 500;
        }

        .badge-role {
            display: inline-block;
            background: #EFF6FF;
            color: var(--primary-blue);
            padding: 2px 8px;
            border-radius: 4px;
            font-size: 0.875rem;
            font-weight: 600;
        }

        .edit-form-modern {
            display: flex;
            flex-direction: column;
            gap: 1.5rem;
        }

        .form-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 1rem;
        }

        .form-group {
            display: flex;
            flex-direction: column;
            gap: 0.5rem;
        }

        .full-width {
            grid-column: span 2;
        }

        .form-group label {
             font-size: 0.875rem;
             font-weight: 600;
             color: var(--text-main);
        }

        .form-input-modern {
            padding: 0.75rem;
            border: 1px solid var(--border-color);
            border-radius: var(--radius-md);
            font-size: 0.95rem;
            transition: all 0.2s;
            width: 100%;
        }

        .form-input-modern:focus {
            border-color: var(--primary-blue);
            outline: none;
            box-shadow: 0 0 0 2px rgba(0, 128, 255, 0.1);
        }

        .modal-actions-modern {
            display: flex;
            justify-content: flex-end;
            gap: var(--spacing-md);
            margin-top: 1rem;
            padding-top: 1rem;
            border-top: 1px solid var(--border-color);
        }
      `}</style>
        </Layout>
    );
};

export default Users;
