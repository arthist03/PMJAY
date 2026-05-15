import { useState, useMemo, useEffect } from 'react';
import { Search, Download, Edit2, Eye, UserX, UserCheck, Filter, Send, Users as UsersIcon, Target, Sparkles, Mail, CheckCircle, XCircle, Clock, Zap, Smartphone, Monitor } from 'lucide-react';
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

import '../styles/global.css';

const Users = () => {
    const { user: currentUser } = useAuth();
    const { data: users, loading } = useCollection('users');
    const { data: aiAccessRequests, loading: loadingRequests } = useCollection(
        currentUser?.role === 'super_admin' ? 'aiAccessRequests' : null
    );
    const { updateDocument, setDocument } = useFirestore('users');
    const { updateDocument: updateRequest } = useFirestore('aiAccessRequests');
    const { exportToExcel } = useExport();

    // AI access is now opt-in: new users start with aiEnabled=false.
    // Super admin must explicitly grant AI access from this panel.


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

    // AI Access Requests — pending requests that need admin attention
    const pendingRequests = useMemo(() => {
        return (aiAccessRequests || []).filter(r => r.status === 'pending');
    }, [aiAccessRequests]);

    // ── Grant AI Access from request card ──
    const handleGrantFromRequest = async (request) => {
        if (!currentUser || currentUser.role !== 'super_admin') return;
        try {
            // 1. Enable AI on the user doc
            await updateDocument(request.uid, { aiEnabled: true });
            // 2. Mark request as approved
            await updateRequest(request.id, { status: 'approved', approvedAt: new Date() });
            toast.success(`✅ AI access granted to ${request.userName}`);

            // 3. Automatically open the confirmation mail
            handleSendConfirmationMail(request);
        } catch {
            toast.error('Failed to grant AI access.');
        }
    };

    // ── Send confirmation mail via mailto ──
    const handleSendConfirmationMail = (request) => {
        const name = request.userName || 'User';
        const firstName = name.split(' ')[0];
        const email = request.userEmail;

        const subject = encodeURIComponent(`\u{1F389} AI Access Granted — Welcome, ${firstName}!`);
        const body = encodeURIComponent(
            `Hi ${firstName},\n\n` +
            `\u{2728} Great news! Your AI access has been ACTIVATED on MediPackages.\n\n` +
            `You now have access to:\n` +
            `\u{1F9E0}  Smart Search — AI-powered package recommendations\n` +
            `\u{1F4F7}  OCR Scanner — Scan and extract package data instantly\n\n` +
            `\u{1F680} Getting Started:\n` +
            `1. Open MediPackages app\n` +
            `2. Switch to \u{2728} Smart Search mode on the home screen\n` +
            `3. Type your query in natural language (e.g. "knee replacement")\n` +
            `4. Let AI guide you step-by-step to the right packages\n\n` +
            `\u{1F4CA} Your AI Quota:\n` +
            `• Daily Token Limit: 100,000 tokens\n` +
            `• Resets every day at 12:00 AM IST\n` +
            `• Use the Settings screen to monitor your usage\n\n` +
            `If you have any questions, feel free to reach out.\n\n` +
            `Best regards,\n` +
            `Team MediPackages \u{1F48A}`
        );

        window.open(`mailto:${email}?subject=${subject}&body=${body}`, '_self');
        toast.success(`Mail client opened for ${firstName}`);
    };

    // ── Dismiss request ──
    const handleDismissRequest = async (request) => {
        try {
            await updateRequest(request.id, { status: 'dismissed', dismissedAt: new Date() });
            toast.success('Request dismissed');
        } catch {
            toast.error('Failed to dismiss request.');
        }
    };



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
        return (users || []).filter(u => u.isActive !== false && u.role !== 'super_admin');
    }, [users]);

    const filteredPushUsers = useMemo(() => {
        let list = [...(activePushUsers || [])];
        if (pushUserSearch.trim()) {
            const q = pushUserSearch.toLowerCase();
            list = list.filter(u =>
                (u.fullName || '').toLowerCase().includes(q) ||
                (u.email || '').toLowerCase().includes(q)
            );
        }
        // Sort: FCM Token first (Yes Device)
        return list.sort((a, b) => (b.fcmToken ? 1 : 0) - (a.fcmToken ? 1 : 0));
    }, [activePushUsers, pushUserSearch]);

    const togglePushUser = (uid) => {
        const user = users.find(u => u.id === uid);
        if (!user || !user.fcmToken) return; // Prevent selecting users without tokens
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

    const handleCopyEmails = () => {
        const emails = filteredUsers.map(u => u.email).filter(Boolean).join(', ');
        if (!emails) {
            toast.error("No emails found to copy.");
            return;
        }
        navigator.clipboard.writeText(emails)
            .then(() => toast.success(`${filteredUsers.length} emails copied to clipboard!`))
            .catch(() => toast.error("Failed to copy emails."));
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

            // Only Super Admin can update roles and AI token limit
            if (currentUser && currentUser.role === 'super_admin') {
                updates.role = editUser.role;
                const parsedLimit = parseInt(editUser.aiLimit);
                if (!isNaN(parsedLimit) && parsedLimit >= 1000) {
                    updates.aiLimit = parsedLimit;
                }
            }

            await updateDocument(editUser.id, updates);
            toast.success("User updated successfully");
            setIsEditModalOpen(false);
        } catch (error) {
            // Error handled in hook
        }
    };

    // ── Toggle AI access (super_admin only) ──
    const handleToggleAiAccess = async (user) => {
        if (!currentUser || currentUser.role !== 'super_admin') return;
        const newVal = !(user.aiEnabled === true);
        try {
            await updateDocument(user.id, { aiEnabled: newVal });
            toast.success(
                newVal
                    ? `✅ AI access granted to ${user.fullName}`
                    : `🔒 AI access revoked from ${user.fullName}`
            );
        } catch {
            toast.error('Failed to update AI access.');
        }
    };

    // ── Toggle Security Bypass (super_admin only) ──
    const handleToggleSecurityExempt = async (user) => {
        if (!currentUser || currentUser.role !== 'super_admin') return;
        const newVal = !user.isSecurityExempt;
        try {
            await updateDocument(user.id, { isSecurityExempt: newVal });
            toast.success(
                newVal
                    ? `🛡️ Security Bypass GRANTED for ${user.fullName}`
                    : `🔐 Security Bypass REVOKED for ${user.fullName}`
            );
        } catch {
            toast.error('Failed to update Security Bypass.');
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

        const backendUrl = import.meta.env.VITE_BACKEND_URL;
        const backendKey = import.meta.env.VITE_BACKEND_API_KEY;

        if (!backendUrl || !backendKey) {
            toast.error("Backend config (VITE_BACKEND_URL/API_KEY) is missing.");
            return;
        }

        setIsPushing(true);
        const toastId = toast.loading(`Broadcasting via secure backend to ${targetUsers.length} user(s)...`);

        try {
            // Prepare messages for batch proxying
            const messages = targetUsers.map(user => ({
                token: user.fcmToken,
                title: pushTitle.replace(/{{name}}/g, user.fullName?.split(' ')[0] || 'User'),
                body: pushBody.replace(/{{name}}/g, user.fullName?.split(' ')[0] || 'User'),
                icon: "not_icon",
                color: "#0052D4"
            }));

            // Proxy to backend (Secures the Service Account Key)
            const response = await fetch(`${backendUrl}/send-push`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'X-API-Key': backendKey
                },
                body: JSON.stringify({ messages })
            });

            if (!response.ok) {
                const errorData = await response.json().catch(() => ({}));
                throw new Error(errorData.detail || "Backend proxy failed");
            }

            const data = await response.json();
            const successful = data.sent || 0;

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

    const isSuperAdmin = currentUser && currentUser.role === 'super_admin';

    const isActuallyOnline = (row) => {
        if (!row.isOnline) return false;
        if (!row.lastActiveAt) return true; // Fallback if old code set isOnline without timestamp
        const lastActiveMs = typeof row.lastActiveAt.toDate === 'function' ? row.lastActiveAt.toDate().getTime() : new Date(row.lastActiveAt).getTime();
        const now = Date.now();
        // Online if pinged within 3 minutes (app pings every 1 min, with safe buffer)
        return (now - lastActiveMs) <= 180000;
    };

    const columns = [
        { header: '#', width: '50px', render: (_, index) => index + 1 },
        {
            header: 'User / Email',
            accessor: 'fullName',
            render: (row) => {
                const isOnline = isActuallyOnline(row);
                const platform = row.platform || row.activeSession?.platform || 'unknown';
                
                let PlatformIcon = null;
                if (platform === 'ios') PlatformIcon = () => <Smartphone size={14} style={{ marginLeft: '6px', color: '#94A3B8' }} title="iOS" />;
                else if (platform === 'android') PlatformIcon = () => <Smartphone size={14} style={{ marginLeft: '6px', color: '#10B981' }} title="Android" />;
                else if (platform === 'web') PlatformIcon = () => <Monitor size={14} style={{ marginLeft: '6px', color: '#3B82F6' }} title="Web" />;
                else PlatformIcon = () => <Smartphone size={14} style={{ marginLeft: '6px', color: '#64748B', opacity: 0.5 }} title="Unknown Platform" />;
                
                return (
                    <div style={{ display: 'flex', flexDirection: 'column' }}>
                        <div className="font-medium" style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                            {isOnline && (
                                <div style={{ width: '8px', height: '8px', borderRadius: '50%', backgroundColor: '#10B981', boxShadow: '0 0 6px #10B981', flexShrink: 0 }} title="Online"></div>
                            )}
                            {row.fullName || 'N/A'}
                            {PlatformIcon && <PlatformIcon />}
                        </div>
                        <span style={{ color: '#94A3B8', fontSize: '0.80rem', marginTop: '2px', marginLeft: isOnline ? '16px' : '0' }}>
                            {row.email || 'N/A'}
                        </span>
                    </div>
                );
            }
        },
        {
            header: 'Dept / Position',
            accessor: 'department',
            render: (row) => (
                <div style={{ display: 'flex', flexDirection: 'column' }}>
                    <span className="font-medium">{row.department || 'N/A'}</span>
                    <span style={{ color: 'var(--text-secondary)', fontSize: '0.80rem', marginTop: '2px' }}>
                        {row.position ? `${row.position}` : 'N/A'}
                        {(row.yearsOfExperience || row.experience) ? ` • ${row.yearsOfExperience || row.experience} Yrs` : ''}
                    </span>
                </div>
            )
        },
        { header: 'Last Login', accessor: 'lastLogin', render: (row) => (row.lastLogin && typeof row.lastLogin.toDate === 'function') ? format(row.lastLogin.toDate(), "dd MMM, h:mm a") : '-' },
        {
            header: 'Status & Plan',
            width: '120px',
            render: (row) => {
                const sub = row.subscription || {};
                const plan = sub.plan || 'free';
                const grantedBy = sub.grantedBy;
                
                let planBadge;
                if (plan === 'pro') planBadge = <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}><Badge type="info" text="Pro" />{grantedBy === 'admin' && <span style={{ fontSize: '0.6rem', color: '#f59e0b' }}>🛡️</span>}</div>;
                else if (plan === 'trial') planBadge = <Badge type="warning" text="Trial" />;
                else planBadge = <Badge type="default" text="Free" />;

                return (
                    <div style={{ display: 'flex', flexDirection: 'column', gap: '6px', alignItems: 'flex-start' }}>
                        <Badge
                            type={row.isActive !== false ? 'success' : 'error'}
                            text={row.isActive !== false ? 'Active' : 'Deactivated'}
                        />
                        {planBadge}
                    </div>
                );
            }
        },
        ...(isSuperAdmin ? [
            {
                header: 'AI Access',
                width: '120px',
                render: (row) => (
                    <div
                        className="ai-toggle-wrapper"
                        onClick={() => handleToggleAiAccess(row)}
                        title={row.aiEnabled === true ? 'AI enabled — click to revoke' : 'AI disabled — click to grant'}
                    >
                        <button className={`modern-toggle ${row.aiEnabled === true ? 'on' : 'off'}`}>
                            <span className="modern-toggle-thumb"></span>
                        </button>
                    </div>
                )
            },
            {
                header: 'Security Bypass',
                width: '130px',
                render: (row) => (
                    <div
                        className="ai-toggle-wrapper"
                        onClick={() => handleToggleSecurityExempt(row)}
                        title={row.isSecurityExempt ? 'Security Bypassed — click to secure' : 'Secured — click to bypass (allows sideloaded APK)'}
                    >
                        <button className={`modern-toggle ${row.isSecurityExempt ? 'on' : 'off'}`}>
                            <span className="modern-toggle-thumb"></span>
                        </button>
                    </div>
                )
            }
        ] : []),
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
                <div style={{ minWidth: 0 }}>
                    <h1 style={{ fontSize: 'clamp(1.1rem, 4vw, 1.75rem)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>Users Management</h1>
                </div>
                <div className="page-header-actions">
                    {currentUser && currentUser.role === 'super_admin' && (
                        <>

                            <button className="btn btn-broadcast" onClick={() => {
                                setPushTargetType('all');
                                setPushTargetIds([]);
                                setPushUserSearch('');
                                setPushUser(null);
                                setPushTitle('');
                                setPushBody('');
                                setIsPushModalOpen(true);
                            }}>
                                <Send size={15} className="icon-lift" /> <span>Broadcast Push</span>
                            </button>
                        </>
                    )}
                    <button className="btn btn-primary" onClick={handleCopyEmails} style={{ marginRight: '10px' }}>
                        <Mail size={15} /> <span>Copy Emails</span>
                    </button>
                    <button className="btn btn-success btn-export" onClick={handleExport}>
                        <Download size={15} /> <span>Export</span>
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

            {/* ━━ AI ACCESS REQUESTS SECTION ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ */}
            {currentUser && currentUser.role === 'super_admin' && (
                <div className="ai-requests-section">
                    <div className="ai-requests-header">
                        <div className="ai-requests-title">
                            <div className="ai-requests-icon-wrap">
                                <Zap size={18} />
                            </div>
                            <h2>AI Access Requests</h2>
                            {pendingRequests.length > 0 && (
                                <span className="ai-requests-badge">{pendingRequests.length}</span>
                            )}
                        </div>
                        <p className="ai-requests-subtitle">Users requesting AI feature access</p>
                    </div>

                    {pendingRequests.length > 0 ? (
                        <div className="ai-requests-grid">
                            {pendingRequests.map((req, i) => (
                                <div
                                    key={req.id}
                                    className="ai-request-card"
                                    style={{ animationDelay: `${i * 0.08}s` }}
                                >
                                    <div className="ai-req-top">
                                        <div className="ai-req-avatar">
                                            {(req.userName || '?')[0].toUpperCase()}
                                        </div>
                                        <div className="ai-req-info">
                                            <strong>{req.userName || 'Unknown'}</strong>
                                            <span className="ai-req-email">{req.userEmail || '-'}</span>
                                        </div>
                                        <div className="ai-req-time">
                                            <Clock size={12} />
                                            {req.requestedAt && typeof req.requestedAt.toDate === 'function'
                                                ? format(req.requestedAt.toDate(), 'dd MMM, h:mm a')
                                                : 'Just now'}
                                        </div>
                                    </div>
                                    <div className="ai-req-details">
                                        {req.hospital && (
                                            <span className="ai-req-tag">🏥 {req.hospital}</span>
                                        )}
                                        {req.position && (
                                            <span className="ai-req-tag">💼 {req.position}</span>
                                        )}
                                        {(req.department || users?.find(u => u.id === req.uid)?.department) && (
                                            <span className="ai-req-tag">🏛️ {req.department || users?.find(u => u.id === req.uid)?.department}</span>
                                        )}
                                    </div>
                                    <div className="ai-req-actions">
                                        <button
                                            className="ai-req-btn grant"
                                            onClick={() => handleGrantFromRequest(req)}
                                            title="Grant AI Access"
                                        >
                                            <CheckCircle size={15} />
                                            <span>Grant Access</span>
                                        </button>
                                        <button
                                            className="ai-req-btn dismiss"
                                            onClick={() => handleDismissRequest(req)}
                                            title="Dismiss request"
                                        >
                                            <XCircle size={14} />
                                        </button>
                                    </div>
                                </div>
                            ))}
                        </div>
                    ) : (
                        <div style={{
                            padding: '2.5rem',
                            textAlign: 'center',
                            background: 'var(--bg-surface-hover)',
                            borderRadius: '16px',
                            border: '1.5px dashed var(--border-color)',
                            color: 'var(--text-secondary)',
                            fontSize: '0.9rem',
                            fontWeight: '600'
                        }}>
                            No pending AI access requests at the moment.
                        </div>
                    )}
                </div>
            )}

            <div className="card">
                <DataTable
                    columns={columns}
                    data={filteredUsers}
                    rowClassName={(row) => isActuallyOnline(row) ? 'online-row' : ''}
                />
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
                            <label>Email</label>
                            <p>{viewUser.email || 'N/A'}</p>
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
                        {isSuperAdmin && (
                            <>
                                <div className="detail-item">
                                    <label>AI Access</label>
                                    <div className="ai-toggle-wrapper" style={{ cursor: 'default' }}>
                                        <button className={`modern-toggle ${viewUser.aiEnabled === true ? 'on' : 'off'}`} style={{ cursor: 'default' }}>
                                            <span className="modern-toggle-thumb"></span>
                                        </button>
                                    </div>
                                </div>
                                <div className="detail-item">
                                    <label>Security Bypass</label>
                                    <div className="ai-toggle-wrapper" style={{ cursor: 'default' }}>
                                        <button className={`modern-toggle ${viewUser.isSecurityExempt ? 'on' : 'off'}`} style={{ cursor: 'default' }}>
                                            <span className="modern-toggle-thumb"></span>
                                        </button>
                                    </div>
                                </div>
                            </>
                        )}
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
                                    <div className="form-input-modern readonly">
                                        {editUser.role === 'admin' ? 'Admin' : 'User'}
                                        <span style={{ marginLeft: '8px', fontSize: '0.7rem', color: 'var(--text-secondary)' }}>(Super Admin only)</span>
                                    </div>
                                )}
                            </div>

                            {/* Token Limit - Super Admin Only */}
                            {currentUser && currentUser.role === 'super_admin' && (
                                <div className="form-group">
                                    <label>AI Token Limit / Day</label>
                                    <input
                                        type="number"
                                        min="1000"
                                        step="1000"
                                        value={editUser.aiLimit ?? 100000}
                                        onChange={(e) => setEditUser({ ...editUser, aiLimit: e.target.value })}
                                        className="form-input-modern"
                                        placeholder="e.g. 100000"
                                    />
                                    <span style={{ fontSize: '0.72rem', color: '#94A3B8' }}>Min 1,000 tokens. Default is 100,000.</span>
                                </div>
                            )}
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
                <Modal
                    isOpen={isPushModalOpen}
                    onClose={() => setIsPushModalOpen(false)}
                    title="Broadcast Push"
                    size="lg"
                >
                    <form onSubmit={handleSendPush} className="push-form-premium">
                        <div className="section-modern">
                            <label className="section-label">Target Audience</label>
                            <div className="audience-cards">
                                <label className={`audience-card ${pushTargetType === 'all' ? 'active' : ''}`}>
                                    <input type="radio" name="target" value="all" checked={pushTargetType === 'all'} onChange={() => setPushTargetType('all')} hidden />
                                    <div className="card-icon-wrap all">
                                        <UsersIcon size={20} />
                                    </div>
                                    <div className="card-content">
                                        <div className="card-title">All Active Users</div>
                                        <div className="card-subtitle">
                                            <span className="badge-pulse"></span>
                                            Broadcast to {activePushUsers.length} active devices
                                        </div>
                                    </div>
                                    {pushTargetType === 'all' && <div className="card-check"><Sparkles size={12} /></div>}
                                </label>

                                <label className={`audience-card ${pushTargetType === 'selected' ? 'active' : ''}`}>
                                    <input type="radio" name="target" value="selected" checked={pushTargetType === 'selected'} onChange={() => setPushTargetType('selected')} hidden />
                                    <div className="card-icon-wrap selected">
                                        <Target size={20} />
                                    </div>
                                    <div className="card-content">
                                        <div className="card-title">Specific Users</div>
                                        <div className="card-subtitle">Choose manually from list</div>
                                    </div>
                                    {pushTargetType === 'selected' && <div className="card-check"><Sparkles size={12} /></div>}
                                </label>
                            </div>

                            {pushTargetType === 'selected' && (
                                <div className="modern-user-selector">
                                    <div className="selector-header">
                                        <Search size={14} className="selector-icon" />
                                        <input
                                            type="text"
                                            placeholder="Search users..."
                                            value={pushUserSearch}
                                            onChange={e => setPushUserSearch(e.target.value)}
                                        />
                                        <div className="selection-count">
                                            {pushTargetIds.length} <span style={{ opacity: 0.7 }}>Selected</span>
                                        </div>
                                    </div>
                                    <div className="user-list-scroller">
                                        {filteredPushUsers.map(user => {
                                            const platform = user.platform || user.activeSession?.platform || 'unknown';
                                            let PlatformIcon = null;
                                            if (platform === 'ios') PlatformIcon = () => <Smartphone size={14} style={{ marginLeft: '6px', color: '#94A3B8' }} title="iOS" />;
                                            else if (platform === 'android') PlatformIcon = () => <Smartphone size={14} style={{ marginLeft: '6px', color: '#10B981' }} title="Android" />;
                                            else if (platform === 'web') PlatformIcon = () => <Monitor size={14} style={{ marginLeft: '6px', color: '#3B82F6' }} title="Web" />;
                                            else PlatformIcon = () => <Smartphone size={14} style={{ marginLeft: '6px', color: '#64748B', opacity: 0.5 }} title="Unknown Platform" />;

                                            return (
                                                <div 
                                                    key={user.id} 
                                                    className={`user-list-item ${pushTargetIds.includes(user.id) ? 'selected' : ''} ${!user.fcmToken ? 'disabled' : ''}`}
                                                    onClick={() => togglePushUser(user.id)}
                                                >
                                                    <div style={{ width: '32px', height: '32px', borderRadius: '8px', background: 'var(--bg-surface-hover)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                                                        <PlatformIcon />
                                                    </div>
                                                    <div className="user-item-info">
                                                        <div className="user-item-name">
                                                            {user.fullName}
                                                        </div>
                                                        <div className="user-item-email">{user.email}</div>
                                                    </div>
                                                    {!user.fcmToken ? (
                                                        <span className="no-token-badge">No Device</span>
                                                    ) : (
                                                        <div className={`checkbox-circle ${pushTargetIds.includes(user.id) ? 'checked' : ''}`}>
                                                            {pushTargetIds.includes(user.id) && <CheckCircle size={14} />}
                                                        </div>
                                                    )}
                                                </div>
                                            );
                                        })}
                                    </div>
                                </div>
                            )}

                            <div className="personalization-alert">
                                <div className="alert-icon-wrap">
                                    <Sparkles size={16} />
                                </div>
                                <div className="alert-text">
                                    Use <code className="tag-code">{"{{name}}"}</code> in your message to insert the user's name automatically.
                                </div>
                            </div>
                        </div>

                        <div className="form-group-modern">
                            <label>Message Title</label>
                            <input
                                type="text"
                                value={pushTitle}
                                onChange={(e) => setPushTitle(e.target.value)}
                                placeholder="e.g. Healthcare update for {{name}}"
                                className="premium-input"
                                required
                            />
                        </div>

                        <div className="form-group-modern" style={{ marginTop: '1rem' }}>
                            <label>Content Description</label>
                            <textarea
                                value={pushBody}
                                onChange={(e) => setPushBody(e.target.value)}
                                placeholder="Write your announcement here..."
                                className="premium-input textarea"
                                rows={4}
                                required
                            />
                        </div>

                        <div className="premium-modal-actions">
                            <button type="button" className="btn-cancel" onClick={() => setIsPushModalOpen(false)} disabled={isPushing}>Cancel</button>
                            <button type="submit" className="btn-send-premium" disabled={isPushing || (pushTargetType === 'all' && activePushUsers.length === 0) || (pushTargetType === 'selected' && pushTargetIds.length === 0)}>
                                {isPushing ? (
                                    <>Processing...</>
                                ) : (
                                    <>Send Broadcast <Send size={16} className="icon-lift" /></>
                                )}
                            </button>
                        </div>
                    </form>
                </Modal>
            )}

            <style>{`
        .push-form-premium {
            display: flex;
            flex-direction: column;
            gap: 1.25rem;
        }

        .section-label {
            font-size: 0.8rem;
            font-weight: 700;
            color: var(--text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.05em;
            margin-bottom: 0.75rem;
            display: block;
        }

        .audience-cards {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 1rem;
            margin-bottom: 1rem;
        }

        .audience-card {
            position: relative;
            display: flex;
            align-items: center;
            gap: 1rem;
            padding: 1rem;
            background: var(--bg-surface-hover);
            border: 1.5px solid var(--border-color);
            border-radius: 12px;
            cursor: pointer;
            transition: all 0.25s cubic-bezier(0.4, 0, 0.2, 1);
            user-select: none;
        }

        .audience-card:hover {
            border-color: #3b82f6;
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(59, 130, 246, 0.08);
        }

        .audience-card.active {
            border-color: var(--primary-blue);
            background: rgba(59, 130, 246, 0.1);
            box-shadow: 0 4px 20px rgba(59, 130, 246, 0.12);
        }

        .card-icon-wrap {
            width: 44px;
            height: 44px;
            border-radius: 10px;
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
            transition: all 0.25s;
        }

        .card-icon-wrap.all { background: #dbeafe; color: #2563eb; }
        .card-icon-wrap.selected { background: #fef3c7; color: #d97706; }

        .audience-card.active .card-icon-wrap.all { background: #2563eb; color: #ffffff; }
        .audience-card.active .card-icon-wrap.selected { background: #d97706; color: #ffffff; }

        .card-title { font-weight: 700; font-size: 0.95rem; color: var(--text-main); }
        .card-subtitle { font-size: 0.75rem; color: var(--text-secondary); margin-top: 2px; display: flex; align-items: center; gap: 6px; }

        .badge-pulse {
            width: 6px;
            height: 6px;
            background: #10b981;
            border-radius: 50%;
            display: inline-block;
            box-shadow: 0 0 0 rgba(16, 185, 129, 0.4);
            animation: pulse 2s infinite;
        }

        @keyframes pulse {
            0% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.7); }
            70% { box-shadow: 0 0 0 6px rgba(16, 185, 129, 0); }
            100% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0); }
        }

        .card-check {
            position: absolute;
            top: -8px;
            right: -8px;
            background: #3b82f6;
            color: white;
            width: 22px;
            height: 22px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            border: 2px solid white;
            animation: bounceIn 0.3s cubic-bezier(0.68, -0.55, 0.27, 1.55);
        }

        @keyframes bounceIn {
            from { transform: scale(0); }
            to { transform: scale(1); }
        }

        .modern-user-selector {
            border: 1.5px solid var(--border-color);
            border-radius: 12px;
            background: var(--bg-surface);
            overflow: hidden;
            margin-bottom: 1.25rem;
            animation: slideDown 0.3s ease-out;
        }

        @keyframes slideDown {
            from { opacity: 0; transform: translateY(-10px); }
            to { opacity: 1; transform: translateY(0); }
        }

        .selector-header {
            padding: 0.75rem 1rem;
            background: var(--bg-surface-hover);
            border-bottom: 1.5px solid var(--border-color);
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .selector-header input {
            border: none;
            background: transparent;
            flex: 1;
            font-size: 0.9rem;
            outline: none;
            color: var(--text-main);
        }

        .selection-count {
            background: #dbeafe;
            color: #1e40af;
            font-size: 0.75rem;
            font-weight: 700;
            padding: 4px 10px;
            border-radius: 99px;
            white-space: nowrap;
        }

        .user-list-scroller {
            max-height: 200px;
            overflow-y: auto;
        }

        .user-list-item {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 0.6rem 1rem;
            border-bottom: 1px solid var(--border-color);
            cursor: pointer;
            transition: background 0.15s;
        }
        .user-list-item:last-child { border-bottom: none; }
        .user-list-item:hover { background: var(--bg-surface-hover); }
        .user-list-item.selected { background: rgba(59, 130, 246, 0.1); }
        .user-list-item.disabled {
            opacity: 0.45;
            cursor: not-allowed;
            filter: grayscale(0.6);
        }

        .user-item-info { display: flex; flex-direction: column; flex: 1; min-width: 0; }
        .user-item-name { font-size: 0.88rem; font-weight: 600; color: var(--text-main); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
        .user-item-email { font-size: 0.72rem; color: var(--text-secondary); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }

        .no-token-badge {
            font-size: 0.62rem;
            font-weight: 700;
            color: #ef4444;
            background: rgba(239, 68, 68, 0.12);
            padding: 3px 8px;
            border-radius: 6px;
            text-transform: uppercase;
            letter-spacing: 0.03em;
            white-space: nowrap;
            flex-shrink: 0;
        }

        .checkbox-circle {
            width: 22px;
            height: 22px;
            border-radius: 50%;
            border: 2px solid var(--border-color);
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
            transition: all 0.2s;
        }
        .checkbox-circle.checked {
            border-color: #3b82f6;
            background: #3b82f6;
            color: white;
        }

        .user-item-row {
            display: flex;
            align-items: center;
            padding: 0.75rem 1rem;
            border-bottom: 1px solid var(--border-color);
            cursor: pointer;
            transition: background 0.2s;
        }

        .user-item-row:last-child { border-bottom: none; }
        .user-item-row:hover { background: var(--bg-surface-hover); }
        .user-item-row.selected { background: rgba(59, 130, 246, 0.1); }

        .checkbox-wrap { margin-right: 12px; }
        .checkbox-wrap input { width: 16px; height: 16px; border-radius: 4px; pointer-events: none; }

        .user-info { display: flex; flex-direction: column; flex: 1; }
        .user-name { font-size: 0.85rem; font-weight: 600; color: var(--text-main); }
        .user-email { font-size: 0.75rem; color: var(--text-secondary); }

        .row-disabled {
            opacity: 0.5;
            background: var(--bg-surface-hover);
            cursor: not-allowed;
            filter: grayscale(1);
        }

        .row-disabled:hover {
            background: #f8fafc !important;
            transform: none !important;
        }

        .no-device-tag {
            font-size: 0.65rem;
            font-weight: 700;
            color: #ef4444;
            background: #fef2f2;
            padding: 2px 6px;
            border-radius: 4px;
            text-transform: uppercase;
        }

        .personalization-alert {
            display: flex;
            align-items: center;
            gap: 12px;
            background: rgba(14, 165, 233, 0.1);
            border: 1px solid rgba(14, 165, 233, 0.3);
            padding: 12px 16px;
            border-radius: 12px;
            margin-bottom: 1.25rem;
        }

        .alert-icon-wrap { color: #38bdf8; flex-shrink: 0; }
        .alert-text { font-size: 0.85rem; color: var(--text-main); line-height: 1.4; }
        .tag-code { background: var(--bg-surface); border: 1px solid rgba(14, 165, 233, 0.3); padding: 2px 6px; border-radius: 6px; font-weight: 700; color: #38bdf8; font-family: ui-monospace, monospace; }

        .form-group-modern label {
            font-size: 0.85rem;
            font-weight: 700;
            color: var(--text-main);
            margin-bottom: 0.5rem;
            display: block;
        }

        .premium-input {
            width: 100%;
            padding: 0.85rem 1rem;
            background: var(--bg-surface-hover);
            border: 1.5px solid var(--border-color);
            border-radius: 10px;
            font-size: 0.95rem;
            transition: all 0.2s;
            color: var(--text-main);
        }

        .premium-input:focus {
            background: var(--bg-surface);
            border-color: var(--primary-blue);
            box-shadow: 0 0 0 4px rgba(59, 130, 246, 0.1);
            outline: none;
        }

        .premium-input::placeholder { color: var(--text-secondary); }
        .premium-input.textarea { resize: none; min-height: 100px; }

        .premium-modal-actions {
            display: flex;
            gap: 1rem;
            margin-top: 1.5rem;
            padding-top: 1.25rem;
            border-top: 1.5px solid #f1f5f9;
        }

        .btn-cancel {
            flex: 1;
            padding: 0.85rem;
            background: var(--bg-surface);
            border: 1.5px solid var(--border-color);
            border-radius: 10px;
            font-weight: 600;
            color: var(--text-secondary);
            transition: all 0.2s;
            cursor: pointer;
        }

        .btn-cancel:hover { background: var(--bg-surface-hover); color: var(--text-main); }

        .btn-send-premium {
            flex: 2;
            padding: 0.85rem;
            background: #2563eb;
            color: white;
            border: none;
            border-radius: 10px;
            font-weight: 700;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            transition: all 0.25s cubic-bezier(0.4, 0, 0.2, 1);
            box-shadow: 0 4px 12px rgba(37, 99, 235, 0.2);
        }

        .btn-send-premium:hover {
            background: #1d4ed8;
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(37, 99, 235, 0.3);
        }

        .btn-send-premium:disabled {
            background: #94a3b8;
            box-shadow: none;
            transform: none;
            cursor: not-allowed;
        }

        .icon-lift { transition: transform 0.2s; }
        .btn-send-premium:hover .icon-lift { transform: translate(3px, -3px); }

        .page-header {
           display: flex;
           justify-content: space-between;
           align-items: center;
           margin-bottom: 1.5rem;
           gap: 0.75rem;
           flex-wrap: wrap;
        }

        .page-header-actions {
           display: flex;
           gap: 0.6rem;
           align-items: center;
           flex-shrink: 0;
           flex-wrap: wrap;
        }

        .btn-broadcast {
           background: linear-gradient(135deg, #6366F1, #4F46E5);
           color: white;
           display: inline-flex;
           align-items: center;
           gap: 6px;
           font-size: 0.88rem;
           padding: 0.55rem 0.95rem;
        }

        .btn-export {
           display: inline-flex;
           align-items: center;
           gap: 6px;
           font-size: 0.88rem;
           padding: 0.55rem 0.95rem;
        }

        .toolbar {
           background: var(--bg-surface);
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
           background: var(--bg-surface-hover);
           color: var(--text-main);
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
           background: var(--bg-surface-hover);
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
            gap: 1.25rem;
        }

        .form-group {
            display: flex;
            flex-direction: column;
            gap: 0.4rem;
        }

        .full-width {
            grid-column: span 2;
        }

        .form-group label {
             font-size: 0.78rem;
             font-weight: 600;
             color: var(--text-secondary);
             text-transform: uppercase;
             letter-spacing: 0.03em;
        }

        .form-input-modern {
            padding: 0.7rem 0.85rem;
            border: 1.5px solid var(--border-color);
            border-radius: 10px;
            font-size: 0.92rem;
            transition: all 0.2s;
            width: 100%;
            background: var(--bg-surface-hover);
            color: var(--text-main);
        }

        .form-input-modern:focus {
            border-color: var(--primary-blue);
            outline: none;
            box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.15);
            background: var(--bg-surface);
        }

        .form-input-modern.readonly {
            background: var(--bg-surface-hover) !important;
            color: var(--text-secondary) !important;
            cursor: not-allowed;
            opacity: 0.7;
        }

        .modal-actions-modern {
            display: flex;
            justify-content: flex-end;
            gap: var(--spacing-md);
            margin-top: 1rem;
            padding-top: 1rem;
            border-top: 1px solid var(--border-color);
        }

        /* ════════════════════════════════════════
           MOBILE  (≤ 640px)
           ════════════════════════════════════════ */
        @media (max-width: 640px) {

          /* Header */
          .page-header { margin-bottom: 1rem; }
          .page-header h1 { font-size: 1.15rem; }
          .btn-broadcast, .btn-export { font-size: 0.78rem; padding: 0.45rem 0.7rem; }
          .btn-broadcast span, .btn-export span { display: inline; }

          /* Toolbar */
          .toolbar {
            flex-direction: column;
            align-items: stretch;
            padding: 0.75rem;
            gap: 0.6rem;
          }
          .search-box { min-width: 0; width: 100%; }
          .filters { flex-direction: column; gap: 0.4rem; }
          .filters select { width: 100%; font-size: 0.82rem; }

          /* Modals — push/edit forms */
          .audience-cards { grid-template-columns: 1fr; gap: 0.6rem; }
          .audience-card { padding: 0.75rem; gap: 0.65rem; }
          .card-icon-wrap { width: 36px; height: 36px; }
          .card-title { font-size: 0.88rem; }

          .form-grid { grid-template-columns: 1fr; }
          .full-width { grid-column: span 1; }
          .user-details-grid { grid-template-columns: 1fr; gap: 0.85rem; }

          .premium-modal-actions { flex-direction: column; gap: 0.6rem; }
          .btn-cancel, .btn-send-premium { flex: unset; width: 100%; }

          .modal-actions-modern { flex-direction: column; gap: 0.5rem; }
          .modal-actions-modern .btn { width: 100%; justify-content: center; }

          .user-list-scroller { max-height: 160px; }
          .personalization-alert { flex-direction: column; gap: 6px; }

          .premium-input { padding: 0.7rem 0.85rem; font-size: 0.88rem; }
          .ai-requests-grid { grid-template-columns: 1fr; }
          .ai-req-actions { flex-direction: column; }
          .ai-req-btn { width: 100%; justify-content: center; }
        }

        /* ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
           AI ACCESS REQUESTS — Premium Glassmorphism 
           ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ */
        .ai-requests-section {
            margin-bottom: 1.5rem;
            animation: fadeInUp 0.5s ease-out;
        }

        @keyframes fadeInUp {
            from { opacity: 0; transform: translateY(16px); }
            to { opacity: 1; transform: translateY(0); }
        }

        .ai-requests-header {
            margin-bottom: 1rem;
        }

        .ai-requests-title {
            display: flex;
            align-items: center;
            gap: 0.6rem;
        }

        .ai-requests-title h2 {
            font-size: 1.15rem;
            font-weight: 800;
            color: var(--text-main);
            margin: 0;
        }

        .ai-requests-icon-wrap {
            width: 34px;
            height: 34px;
            border-radius: 10px;
            background: linear-gradient(135deg, #6366f1, #8b5cf6);
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            box-shadow: 0 4px 12px rgba(99, 102, 241, 0.3);
        }

        .ai-requests-badge {
            background: linear-gradient(135deg, #ef4444, #dc2626);
            color: white;
            font-size: 0.72rem;
            font-weight: 800;
            padding: 2px 8px;
            border-radius: 999px;
            min-width: 22px;
            text-align: center;
            box-shadow: 0 2px 8px rgba(239, 68, 68, 0.35);
            animation: badgePulse 2s infinite;
        }

        @keyframes badgePulse {
            0%, 100% { box-shadow: 0 2px 8px rgba(239, 68, 68, 0.35); }
            50% { box-shadow: 0 2px 16px rgba(239, 68, 68, 0.6); }
        }

        .ai-requests-subtitle {
            font-size: 0.82rem;
            color: #94A3B8;
            margin: 4px 0 0 42px;
        }

        .ai-requests-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(360px, 1fr));
            gap: 1rem;
        }

        .ai-request-card {
            background: var(--bg-surface-hover);
            border: 1.5px solid var(--border-color);
            border-radius: 16px;
            padding: 1.15rem;
            transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
            animation: cardSlideIn 0.4s ease-out both;
            position: relative;
            overflow: hidden;
        }

        .ai-request-card::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 3px;
            background: linear-gradient(90deg, #6366f1, #8b5cf6, #a78bfa);
            border-radius: 16px 16px 0 0;
        }

        @keyframes cardSlideIn {
            from { opacity: 0; transform: translateY(12px) scale(0.97); }
            to { opacity: 1; transform: translateY(0) scale(1); }
        }

        .ai-request-card:hover {
            border-color: #a5b4fc;
            box-shadow: 0 8px 28px rgba(99, 102, 241, 0.12);
            transform: translateY(-2px);
        }

        .ai-req-top {
            display: flex;
            align-items: center;
            gap: 0.75rem;
            margin-bottom: 0.85rem;
        }

        .ai-req-avatar {
            width: 40px;
            height: 40px;
            border-radius: 12px;
            background: linear-gradient(135deg, #6366f1, #8b5cf6);
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            font-weight: 800;
            font-size: 1rem;
            flex-shrink: 0;
            box-shadow: 0 3px 10px rgba(99, 102, 241, 0.25);
        }

        .ai-req-info {
            flex: 1;
            min-width: 0;
            display: flex;
            flex-direction: column;
            gap: 1px;
        }

        .ai-req-info strong {
            font-size: 0.92rem;
            font-weight: 700;
            color: var(--text-main);
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .ai-req-email {
            font-size: 0.78rem;
            color: #94A3B8;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .ai-req-time {
            display: flex;
            align-items: center;
            gap: 4px;
            font-size: 0.72rem;
            color: #94a3b8;
            font-weight: 600;
            white-space: nowrap;
            flex-shrink: 0;
        }

        .ai-req-details {
            display: flex;
            flex-wrap: wrap;
            gap: 0.4rem;
            margin-bottom: 0.85rem;
        }

        .ai-req-tag {
            font-size: 0.75rem;
            font-weight: 600;
            padding: 3px 9px;
            border-radius: 8px;
            background: #f1f5f9;
            color: #475569;
            border: 1px solid #e2e8f0;
        }

        .ai-req-actions {
            display: flex;
            gap: 0.45rem;
            flex-wrap: wrap;
        }

        .ai-req-btn {
            display: inline-flex;
            align-items: center;
            gap: 5px;
            padding: 0.45rem 0.75rem;
            border-radius: 10px;
            font-size: 0.8rem;
            font-weight: 700;
            border: 1.5px solid transparent;
            cursor: pointer;
            transition: all 0.25s cubic-bezier(0.4, 0, 0.2, 1);
        }

        .ai-req-btn.grant {
            background: linear-gradient(135deg, #10b981, #059669);
            color: white;
            box-shadow: 0 3px 10px rgba(16, 185, 129, 0.25);
        }

        .ai-req-btn.grant:hover {
            transform: translateY(-1px);
            box-shadow: 0 5px 16px rgba(16, 185, 129, 0.35);
        }

        .ai-req-btn.mail {
            background: linear-gradient(135deg, #6366f1, #4f46e5);
            color: white;
            box-shadow: 0 3px 10px rgba(99, 102, 241, 0.25);
        }

        .ai-req-btn.mail:hover {
            transform: translateY(-1px);
            box-shadow: 0 5px 16px rgba(99, 102, 241, 0.35);
        }

        .ai-req-btn.dismiss {
            background: transparent;
            border-color: #fee2e2;
            color: #ef4444;
            padding: 0.45rem;
        }

        .ai-req-btn.dismiss:hover {
            background: #fef2f2;
            border-color: #fca5a5;
        }
      `}</style>
        </Layout>
    );
};

export default Users;
