import { useState, useMemo } from 'react';
import { Search, Download, Edit2, Eye, UserX, UserCheck, Filter } from 'lucide-react';
import { format } from 'date-fns';
import toast from 'react-hot-toast';
import Sidebar from '../components/Sidebar';
import DataTable from '../components/DataTable';
import Badge from '../components/Badge';
import Modal from '../components/Modal';
import { useCollection, useFirestore } from '../hooks/useFirestore';
import { useExport } from '../hooks/useExport';
import { useAuth } from '../hooks/useAuth';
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

    const handleExport = () => {
        const exportData = filteredUsers.map(u => ({
            Name: u.fullName,
            Email: u.email,
            Department: u.department,
            Position: u.position,
            Experience: u.yearsOfExperience || u.experience,
            LastLogin: (u.lastLogin && typeof u.lastLogin.toDate === 'function') ? format(u.lastLogin.toDate(), "dd MMM yyyy, h:mm a") : '-',
            Status: u.isActive !== false ? 'Active' : 'Deactivated'
        }));
        exportToExcel(exportData, `MediPackages_Users_${format(new Date(), 'yyyy-MM-dd')}`);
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

    const columns = [
        { header: '#', width: '50px', render: (_, index) => index + 1 },
        { header: 'Name', accessor: 'fullName', render: (row) => <div className="font-medium">{row.fullName || 'N/A'}</div> },
        { header: 'Email', accessor: 'email', render: (row) => <div className="text-sm text-secondary">{row.email}</div> },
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
            header: 'Actions', width: '120px', render: (row) => (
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
        <div className="main-layout">
            <Sidebar />
            <main className="main-content">
                <div className="page-header">
                    <h1>Users Management</h1>
                    <button className="btn btn-success" onClick={handleExport}>
                        <Download size={16} style={{ marginRight: '8px' }} /> Export Excel
                    </button>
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
                                <label>Email Address</label>
                                <p>{viewUser.email}</p>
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

            </main>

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
        </div>
    );
};

export default Users;
