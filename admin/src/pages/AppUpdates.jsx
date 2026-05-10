import { useState, useEffect, useMemo } from 'react';
import { UploadCloud, Save, Smartphone, FileUp, Info, ShieldAlert, Box, Link, Apple, Search, Users, CheckCircle, X } from 'lucide-react';
import { toast } from 'react-hot-toast';
import { db, storage } from '../firebase';
import { doc, getDoc, setDoc, collection, getDocs } from 'firebase/firestore';
import { ref, uploadBytesResumable, getDownloadURL } from 'firebase/storage';
import '../styles/global.css';
import Layout from '../components/Layout';

const AppUpdates = () => {
    const [loading, setLoading] = useState(true);
    const [uploading, setUploading] = useState(false);
    const [uploadProgress, setUploadProgress] = useState(0);
    const [activeTab, setActiveTab] = useState('android'); // 'android' | 'ios'

    // Users for targeting
    const [allUsers, setAllUsers] = useState([]);
    const [targetMode, setTargetMode] = useState('all'); // 'all' | 'selected'
    const [selectedUserIds, setSelectedUserIds] = useState([]);
    const [userSearch, setUserSearch] = useState('');

    const [config, setConfig] = useState({
        android_version: '',
        android_url: '',
        android_text: '',
        android_force_update: false,
        android_release_notes: '',
        ios_version: '',
        ios_url: '',
        ios_text: '',
        ios_force_update: false,
        ios_release_notes: '',
        target_mode: 'all',
        target_user_ids: [],
    });

    const [selectedFile, setSelectedFile] = useState(null);

    useEffect(() => {
        fetchConfig();
        fetchUsers();
    }, []);

    const fetchConfig = async () => {
        try {
            const docRef = doc(db, 'app_config', 'deploy_config');
            const docSnap = await getDoc(docRef);

            if (docSnap.exists()) {
                const data = docSnap.data();
                setConfig(prev => ({
                    ...prev,
                    // Map old fields for backward compat
                    android_version: data.android_version || '',
                    android_url: data.android_url || data.apk_url || '',
                    android_text: data.android_text || '',
                    android_force_update: data.android_force_update ?? data.force_update ?? false,
                    android_release_notes: data.android_release_notes || data.release_notes || '',
                    ios_version: data.ios_version || '',
                    ios_url: data.ios_url || '',
                    ios_text: data.ios_text || '',
                    ios_force_update: data.ios_force_update ?? false,
                    ios_release_notes: data.ios_release_notes || '',
                    target_mode: data.target_mode || 'all',
                    target_user_ids: data.target_user_ids || [],
                    updated_at: data.updated_at || null,
                }));
                setTargetMode(data.target_mode || 'all');
                setSelectedUserIds(data.target_user_ids || []);
            }
        } catch (error) {
            console.error('Error fetching config:', error);
            toast.error('Failed to load configuration');
        } finally {
            setLoading(false);
        }
    };

    const fetchUsers = async () => {
        try {
            const snap = await getDocs(collection(db, 'users'));
            const users = snap.docs.map(d => ({ id: d.id, ...d.data() }))
                .filter(u => u.isActive !== false && u.role !== 'super_admin');
            setAllUsers(users);
        } catch (err) {
            console.error('Error fetching users:', err);
        }
    };

    const filteredUsers = useMemo(() => {
        if (!userSearch.trim()) return allUsers;
        const q = userSearch.toLowerCase();
        return allUsers.filter(u =>
            (u.fullName || '').toLowerCase().includes(q) ||
            (u.email || '').toLowerCase().includes(q) ||
            (u.department || '').toLowerCase().includes(q)
        );
    }, [allUsers, userSearch]);

    const toggleUser = (uid) => {
        setSelectedUserIds(prev =>
            prev.includes(uid) ? prev.filter(id => id !== uid) : [...prev, uid]
        );
    };

    const handleFileChange = (e) => {
        if (e.target.files[0]) {
            setSelectedFile(e.target.files[0]);
        }
    };

    const handleDeploy = async (e) => {
        e.preventDefault();
        const platform = activeTab;
        const versionKey = `${platform}_version`;
        const urlKey = `${platform}_url`;

        if (!config[versionKey]) {
            toast.error('Version number is required');
            return;
        }
        if (platform === 'android' && !selectedFile && !config[urlKey] && !config[`${platform}_text`]) {
            toast.error('Please upload an APK, enter a URL, or provide instructions');
            return;
        }
        if (platform === 'ios' && !config[urlKey] && !config[`${platform}_text`]) {
            toast.error('Please enter a URL or provide fallback instructions');
            return;
        }
        if (targetMode === 'selected' && selectedUserIds.length === 0) {
            toast.error('Please select at least one user');
            return;
        }

        setUploading(true);
        const toastId = toast.loading('Starting deployment...');

        try {
            let downloadURL = config[urlKey];

            // Upload APK if selected (Android only)
            if (platform === 'android' && selectedFile) {
                toast.loading(`Uploading APK: 0%`, { id: toastId });
                const storageRef = ref(storage, `apk_uploads/v${config.android_version}/${selectedFile.name}`);
                const uploadTask = uploadBytesResumable(storageRef, selectedFile);

                await new Promise((resolve, reject) => {
                    uploadTask.on('state_changed',
                        (snapshot) => {
                            const progress = (snapshot.bytesTransferred / snapshot.totalBytes) * 100;
                            setUploadProgress(progress);
                            toast.loading(`Uploading APK: ${Math.round(progress)}%`, { id: toastId });
                        },
                        (error) => reject(error),
                        async () => {
                            downloadURL = await getDownloadURL(uploadTask.snapshot.ref);
                            resolve();
                        }
                    );
                });
            }

            // Build the updated config
            toast.loading('Updating configuration...', { id: toastId });
            const updatedConfig = {
                ...config,
                [urlKey]: downloadURL,
                target_mode: targetMode,
                target_user_ids: targetMode === 'selected' ? selectedUserIds : [],
                updated_at: new Date().toISOString(),
                // Keep backward compat fields
                apk_url: platform === 'android' ? downloadURL : (config.android_url || config.apk_url || ''),
                force_update: platform === 'android' ? config.android_force_update : (config.android_force_update ?? false),
                release_notes: platform === 'android' ? config.android_release_notes : (config.android_release_notes || ''),
            };

            await setDoc(doc(db, 'app_config', 'deploy_config'), updatedConfig);

            const label = platform === 'android' ? 'Android' : 'iOS';
            toast.success(`${label} v${config[versionKey]} deployed successfully!`, { id: toastId });
            setConfig(prev => ({ ...prev, [urlKey]: downloadURL }));
            setSelectedFile(null);
            setUploadProgress(0);
        } catch (error) {
            console.error('Error saving update:', error);
            toast.error('Deployment failed: ' + error.message, { id: toastId });
        } finally {
            setUploading(false);
        }
    };

    if (loading) return (
        <Layout>
            <div className="loading-state">
                <div className="spinner"></div>
                <p>Loading deployment configuration...</p>
            </div>
        </Layout>
    );

    const prefix = activeTab; // 'android' or 'ios'

    return (
        <Layout>
            <div className="page-container">
                <header className="page-header">
                    <div className="header-content">
                        <div>
                            <h1 className="page-title">App Deployment</h1>
                            <p className="page-subtitle">Manage app versions and OTA updates for Android & iOS</p>
                        </div>
                        <div className="version-badges">
                            <div className="current-badge">
                                <span className="label">🤖 Android</span>
                                <span className="version">{config.android_version || 'v0.0.0'}</span>
                            </div>
                            <div className="current-badge ios-badge">
                                <span className="label">🍎 iOS</span>
                                <span className="version">{config.ios_version || 'v0.0.0'}</span>
                            </div>
                        </div>
                    </div>
                </header>

                {/* Platform Tabs */}
                <div className="platform-tabs">
                    <button
                        className={`tab-btn ${activeTab === 'android' ? 'active android' : ''}`}
                        onClick={() => setActiveTab('android')}
                    >
                        <Smartphone size={18} />
                        Android
                    </button>
                    <button
                        className={`tab-btn ${activeTab === 'ios' ? 'active ios' : ''}`}
                        onClick={() => setActiveTab('ios')}
                    >
                        <Apple size={18} />
                        iOS
                    </button>
                </div>

                <div className="deployment-grid">
                    {/* LEFT: Update Form */}
                    <div className="main-column">
                        <form onSubmit={handleDeploy} className="card deployment-card">
                            <div className="card-header">
                                <div className={`icon-wrapper ${activeTab === 'android' ? 'bg-green' : 'bg-dark'}`}>
                                    {activeTab === 'android' ? <Smartphone size={24} /> : <Apple size={24} />}
                                </div>
                                <div>
                                    <h3>{activeTab === 'android' ? 'Android' : 'iOS'} Release</h3>
                                    <p>Configure and deploy a new {activeTab === 'android' ? 'Android' : 'iOS'} version</p>
                                </div>
                            </div>

                            <div className="form-grid">
                                <div className="form-group">
                                    <label>Version Number</label>
                                    <div className="input-wrapper">
                                        <Box size={18} className="input-icon" />
                                        <input
                                            type="text"
                                            value={config[`${prefix}_version`]}
                                            onChange={(e) => setConfig({ ...config, [`${prefix}_version`]: e.target.value })}
                                            placeholder="e.g. 1.0.1"
                                            className="input-field with-icon"
                                            required
                                        />
                                    </div>
                                    <small className="hint">Must be higher than the current live version.</small>
                                </div>

                                <div className="form-group">
                                    <label>{activeTab === 'android' ? 'Update URL (Optional if uploading APK)' : 'App Store / TestFlight URL'}</label>
                                    <div className="input-wrapper">
                                        <Link size={18} className="input-icon" />
                                        <input
                                            type="url"
                                            value={config[`${prefix}_url`]}
                                            onChange={(e) => setConfig({ ...config, [`${prefix}_url`]: e.target.value })}
                                            placeholder={activeTab === 'android' ? 'https://play.google.com/store/...' : 'https://apps.apple.com/...'}
                                            className="input-field with-icon"
                                            required={activeTab === 'ios'}
                                        />
                                    </div>
                                </div>

                                <div className="form-group checkbox-section">
                                    <label className={`checkbox-card ${config[`${prefix}_force_update`] ? 'checked' : ''}`}>
                                        <input
                                            type="checkbox"
                                            checked={config[`${prefix}_force_update`]}
                                            onChange={(e) => setConfig({ ...config, [`${prefix}_force_update`]: e.target.checked })}
                                        />
                                        <div className="checkbox-content">
                                            <div className="cb-header">
                                                <ShieldAlert size={20} className={config[`${prefix}_force_update`] ? 'text-red' : 'text-gray'} />
                                                <span className="cb-title">Force Update</span>
                                            </div>
                                            <p className="cb-desc">Users will be blocked from using the app until they update.</p>
                                        </div>
                                    </label>
                                </div>

                                <div className="form-group full-width">
                                    <label>Update Instructions (Optional)</label>
                                    <div className="input-wrapper">
                                        <Info size={18} className="input-icon" />
                                        <input
                                            type="text"
                                            value={config[`${prefix}_text`]}
                                            onChange={(e) => setConfig({ ...config, [`${prefix}_text`]: e.target.value })}
                                            placeholder="e.g. Please update via TestFlight or contact admin."
                                            className="input-field with-icon"
                                        />
                                    </div>
                                    <small className="hint">Additional instructions to show to users (e.g. manual update steps).</small>
                                </div>
                            </div>

                            <div className="form-group">
                                <label>Release Notes</label>
                                <textarea
                                    value={config[`${prefix}_release_notes`]}
                                    onChange={(e) => setConfig({ ...config, [`${prefix}_release_notes`]: e.target.value })}
                                    rows={4}
                                    className="input-field"
                                    placeholder="- Added new feature X&#10;- Fixed bug Y&#10;- Improved performance"
                                />
                            </div>

                            {/* APK Upload - Android Only */}
                            {activeTab === 'android' && (
                                <div className="form-group">
                                    <label>APK File (Optional)</label>
                                    <div className={`upload-zone ${selectedFile ? 'has-file' : ''}`}>
                                        <input
                                            type="file"
                                            accept=".apk"
                                            onChange={handleFileChange}
                                            id="apk-upload"
                                            hidden
                                        />
                                        <label htmlFor="apk-upload" className="upload-label">
                                            <div className="cloud-icon">
                                                <UploadCloud size={40} />
                                            </div>
                                            <div className="upload-text">
                                                {selectedFile ? (
                                                    <span className="filename">{selectedFile.name}</span>
                                                ) : (
                                                    <span>Click or Drag APK here</span>
                                                )}
                                                <span className="filesize">
                                                    {selectedFile ? (selectedFile.size / 1024 / 1024).toFixed(2) + ' MB' : 'Supports .apk only'}
                                                </span>
                                            </div>
                                        </label>
                                    </div>

                                    {uploading && (
                                        <div className="progress-container">
                                            <div className="progress-info">
                                                <span>Uploading...</span>
                                                <span>{Math.round(uploadProgress)}%</span>
                                            </div>
                                            <div className="progress-bar-bg">
                                                <div className="progress-bar-fill" style={{ width: `${uploadProgress}%` }}></div>
                                            </div>
                                        </div>
                                    )}
                                </div>
                            )}

                            {/* User Targeting Section */}
                            <div className="targeting-section">
                                <h4><Users size={18} /> Deployment Target</h4>
                                <div className="target-options">
                                    <label className={`target-option ${targetMode === 'all' ? 'active' : ''}`}>
                                        <input
                                            type="radio"
                                            name="targetMode"
                                            value="all"
                                            checked={targetMode === 'all'}
                                            onChange={() => setTargetMode('all')}
                                        />
                                        <div className="target-content">
                                            <span className="target-title">📢 All Users</span>
                                            <span className="target-desc">Push update to every user</span>
                                        </div>
                                    </label>
                                    <label className={`target-option ${targetMode === 'selected' ? 'active' : ''}`}>
                                        <input
                                            type="radio"
                                            name="targetMode"
                                            value="selected"
                                            checked={targetMode === 'selected'}
                                            onChange={() => setTargetMode('selected')}
                                        />
                                        <div className="target-content">
                                            <span className="target-title">🎯 Selected Users</span>
                                            <span className="target-desc">Choose specific users to update</span>
                                        </div>
                                    </label>
                                </div>

                                {targetMode === 'selected' && (
                                    <div className="user-selector">
                                        <div className="selector-header">
                                            <div className="selector-search">
                                                <Search size={16} />
                                                <input
                                                    type="text"
                                                    placeholder="Search users..."
                                                    value={userSearch}
                                                    onChange={(e) => setUserSearch(e.target.value)}
                                                />
                                            </div>
                                            <div className="selector-actions">
                                                <button type="button" className="btn-sm" onClick={() => setSelectedUserIds(allUsers.map(u => u.id))}>Select All</button>
                                                <button type="button" className="btn-sm btn-outline" onClick={() => setSelectedUserIds([])}>Clear</button>
                                            </div>
                                        </div>
                                        {selectedUserIds.length > 0 && (
                                            <div className="selected-count">
                                                <CheckCircle size={14} />
                                                {selectedUserIds.length} user{selectedUserIds.length > 1 ? 's' : ''} selected
                                            </div>
                                        )}
                                        <div className="user-list">
                                            {filteredUsers.map(user => (
                                                <label key={user.id} className={`user-item ${selectedUserIds.includes(user.id) ? 'selected' : ''}`}>
                                                    <input
                                                        type="checkbox"
                                                        checked={selectedUserIds.includes(user.id)}
                                                        onChange={() => toggleUser(user.id)}
                                                    />
                                                    <div className="user-info">
                                                        <span className="user-name">{user.fullName || 'No Name'}</span>
                                                        <span className="user-email">{user.email}</span>
                                                    </div>
                                                    {user.department && <span className="user-dept">{user.department}</span>}
                                                </label>
                                            ))}
                                            {filteredUsers.length === 0 && (
                                                <p className="no-users">No users found</p>
                                            )}
                                        </div>
                                    </div>
                                )}
                            </div>

                            <div className="form-actions">
                                <button type="submit" className="btn btn-primary btn-lg" disabled={uploading}>
                                    {uploading ? 'Deploying...' : `Deploy ${activeTab === 'android' ? 'Android' : 'iOS'} Update`}
                                    {!uploading && <Save size={18} />}
                                </button>
                            </div>
                        </form>
                    </div>

                    {/* RIGHT: Status */}
                    <div className="side-column">
                        <div className="card status-card">
                            <div className="card-header">
                                <div className="icon-wrapper bg-blue">
                                    <Info size={24} />
                                </div>
                                <h3>Current Status</h3>
                            </div>

                            <h5 className="status-section-title">🤖 Android</h5>
                            <div className="status-list">
                                <div className="status-item">
                                    <span className="label">Version</span>
                                    <span className="value">{config.android_version || 'N/A'}</span>
                                </div>
                                <div className="status-item">
                                    <span className="label">Update Type</span>
                                    <span className={`badge ${config.android_force_update ? 'badge-red' : 'badge-green'}`}>
                                        {config.android_force_update ? 'Forced' : 'Optional'}
                                    </span>
                                </div>
                                {config.android_url && (
                                    <div className="status-item">
                                        <a href={config.android_url} target="_blank" rel="noreferrer" className="mini-link">Open Link ↗</a>
                                    </div>
                                )}
                            </div>

                            <h5 className="status-section-title" style={{ marginTop: '1.5rem' }}>🍎 iOS</h5>
                            <div className="status-list">
                                <div className="status-item">
                                    <span className="label">Version</span>
                                    <span className="value">{config.ios_version || 'N/A'}</span>
                                </div>
                                <div className="status-item">
                                    <span className="label">Update Type</span>
                                    <span className={`badge ${config.ios_force_update ? 'badge-red' : 'badge-green'}`}>
                                        {config.ios_force_update ? 'Forced' : 'Optional'}
                                    </span>
                                </div>
                                {config.ios_url && (
                                    <div className="status-item">
                                        <a href={config.ios_url} target="_blank" rel="noreferrer" className="mini-link">Open Link ↗</a>
                                    </div>
                                )}
                            </div>

                            <div className="status-list" style={{ marginTop: '1.5rem' }}>
                                <div className="status-item">
                                    <span className="label">Target</span>
                                    <span className={`badge ${config.target_mode === 'all' ? 'badge-green' : 'badge-blue'}`}>
                                        {config.target_mode === 'all' ? 'All Users' : `${(config.target_user_ids || []).length} Selected`}
                                    </span>
                                </div>
                                <div className="status-item">
                                    <span className="label">Last Updated</span>
                                    <span className="value text-sm">
                                        {config.updated_at ? new Date(config.updated_at).toLocaleDateString() : 'Never'}
                                    </span>
                                </div>
                            </div>
                        </div>

                        <div className="card guide-card">
                            <h4><Info size={18} /> Deployment Guide</h4>
                            <ul>
                                <li>Increment the <strong>Version Number</strong> in <code>pubspec.yaml</code> before building.</li>
                                <li>For <strong>Android</strong>, upload APK or paste a Play Store link.</li>
                                <li>For <strong>iOS</strong>, paste an App Store or TestFlight link.</li>
                                <li>Use <strong>Selected Users</strong> for beta testing before rolling out to everyone.</li>
                            </ul>
                        </div>
                    </div>
                </div>
            </div>

            <style>{`
                .deployment-grid {
                    display: grid;
                    grid-template-columns: 2fr 1fr;
                    gap: 2rem;
                }

                .page-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                }

                .header-content {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    width: 100%;
                }

                .version-badges {
                    display: flex;
                    gap: 0.75rem;
                }

                .current-badge {
                    background: var(--bg-surface);
                    padding: 0.5rem 1rem;
                    border-radius: var(--radius-lg);
                    box-shadow: var(--shadow-sm);
                    display: flex;
                    flex-direction: column;
                    align-items: flex-end;
                    border: 1px solid var(--border-color);
                }
                .current-badge .label {
                    font-size: 0.75rem;
                    color: var(--text-secondary);
                    text-transform: uppercase;
                    letter-spacing: 0.5px;
                }
                .current-badge .version {
                    font-size: 1.25rem;
                    font-weight: 700;
                    color: #10B981;
                }
                .ios-badge .version {
                    color: #6366F1;
                }

                /* Platform Tabs */
                .platform-tabs {
                    display: flex;
                    gap: 0.5rem;
                    margin-bottom: 1.5rem;
                    background: var(--bg-surface);
                    padding: 0.375rem;
                    border-radius: var(--radius-lg);
                    box-shadow: var(--shadow-sm);
                    width: fit-content;
                    border: 1px solid var(--border-color);
                }
                .tab-btn {
                    padding: 0.625rem 1.5rem;
                    border: none;
                    border-radius: var(--radius-md);
                    cursor: pointer;
                    font-weight: 600;
                    font-size: 0.9rem;
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    background: transparent;
                    color: var(--text-secondary);
                    transition: all 0.25s;
                }
                .tab-btn:hover { background: #F1F5F9; }
                .tab-btn.active.android {
                    background: linear-gradient(135deg, #10B981, #059669);
                    color: white;
                    box-shadow: 0 2px 8px rgba(16, 185, 129, 0.3);
                }
                .tab-btn.active.ios {
                    background: linear-gradient(135deg, #6366F1, #4F46E5);
                    color: white;
                    box-shadow: 0 2px 8px rgba(99, 102, 241, 0.3);
                }

                .card-header {
                    display: flex;
                    align-items: center;
                    gap: 1rem;
                    margin-bottom: 2rem;
                    padding-bottom: 1rem;
                    border-bottom: 1px solid var(--border-color);
                }
                .card-header h3 { margin: 0; font-size: 1.25rem; }
                .card-header p { margin: 0; color: var(--text-secondary); font-size: 0.9rem; }

                .icon-wrapper {
                    width: 48px;
                    height: 48px;
                    border-radius: 12px;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    color: white;
                    flex-shrink: 0;
                }
                .bg-blue { background: linear-gradient(135deg, #3B82F6, #2563EB); }
                .bg-green { background: linear-gradient(135deg, #10B981, #059669); }
                .bg-dark { background: linear-gradient(135deg, #6366F1, #4F46E5); }

                .input-wrapper { position: relative; }
                .input-icon {
                    position: absolute;
                    left: 1rem;
                    top: 50%;
                    transform: translateY(-50%);
                    color: var(--text-secondary);
                }
                .input-field.with-icon { padding-left: 3rem; }

                .checkbox-card {
                    display: block;
                    cursor: pointer;
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    padding: 1rem;
                    transition: all 0.2s;
                }
                .checkbox-card:hover { border-color: var(--primary-blue); }
                .checkbox-card.checked {
                    background-color: #FEF2F2;
                    border-color: #EF4444;
                }
                .checkbox-card input { display: none; }
                .cb-header { display: flex; align-items: center; gap: 0.5rem; margin-bottom: 0.25rem; }
                .cb-title { font-weight: 600; font-size: 1rem; }
                .cb-desc { font-size: 0.875rem; color: var(--text-secondary); margin: 0; }
                .text-red { color: #DC2626; }
                .text-gray { color: #9CA3AF; }

                .upload-zone {
                    border: 2px dashed var(--border-color);
                    border-radius: var(--radius-lg);
                    padding: 2rem;
                    background: var(--bg-surface-hover);
                    transition: all 0.2s;
                    cursor: pointer;
                }
                .upload-zone:hover {
                    background: var(--sidebar-hover);
                    border-color: var(--primary-blue);
                }
                .upload-zone.has-file {
                    background: rgba(37, 99, 235, 0.1);
                    border-color: var(--primary-blue);
                    border-style: solid;
                }
                .upload-label {
                    display: flex;
                    flex-direction: column;
                    align-items: center;
                    gap: 1rem;
                    cursor: pointer;
                    width: 100%;
                }
                .cloud-icon {
                    background: var(--bg-surface);
                    padding: 1rem;
                    border-radius: 50%;
                    box-shadow: var(--shadow-sm);
                    color: var(--primary-blue);
                }
                .upload-text {
                    text-align: center;
                    display: flex;
                    flex-direction: column;
                    gap: 0.25rem;
                }
                .filename { font-weight: 600; color: var(--text-main); }
                .filesize { color: var(--text-secondary); font-size: 0.875rem; }

                .progress-container { margin-top: 1rem; }
                .progress-info { display: flex; justify-content: space-between; font-size: 0.875rem; margin-bottom: 0.5rem; }
                .progress-bar-bg { height: 8px; background: #E2E8F0; border-radius: 4px; overflow: hidden; }
                .progress-bar-fill { height: 100%; background: var(--primary-blue); transition: width 0.3s ease; }

                /* Targeting Section */
                .targeting-section {
                    margin-top: 1rem;
                    padding: 1.25rem;
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-lg);
                    background: var(--bg-surface-hover);
                }
                .targeting-section h4 {
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    margin: 0 0 1rem 0;
                    font-size: 1rem;
                    color: var(--text-main);
                }
                .target-options {
                    display: grid;
                    grid-template-columns: 1fr 1fr;
                    gap: 0.75rem;
                    margin-bottom: 1rem;
                }
                .target-option {
                    display: flex;
                    align-items: center;
                    gap: 0.75rem;
                    padding: 1rem;
                    border: 2px solid var(--border-color);
                    border-radius: var(--radius-md);
                    cursor: pointer;
                    transition: all 0.2s;
                    background: var(--bg-surface);
                }
                .target-option:hover { border-color: var(--primary-blue); }
                .target-option.active {
                    border-color: var(--primary-blue);
                    background: rgba(37, 99, 235, 0.1);
                }
                .target-option input { display: none; }
                .target-content { display: flex; flex-direction: column; }
                .target-title { font-weight: 600; font-size: 0.95rem; }
                .target-desc { font-size: 0.8rem; color: var(--text-secondary); }

                /* User Selector */
                .user-selector {
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    background: var(--bg-surface);
                    overflow: hidden;
                }
                .selector-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding: 0.75rem;
                    background: var(--bg-surface-hover);
                    border-bottom: 1px solid var(--border-color);
                    gap: 0.5rem;
                }
                .selector-search {
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    flex: 1;
                    color: var(--text-secondary);
                }
                .selector-search input {
                    border: none;
                    background: transparent;
                    font-size: 0.875rem;
                    outline: none;
                    width: 100%;
                }
                .selector-actions {
                    display: flex;
                    gap: 0.375rem;
                }
                .btn-sm {
                    padding: 0.25rem 0.625rem;
                    font-size: 0.75rem;
                    border-radius: 6px;
                    border: 1px solid var(--primary-blue);
                    background: var(--primary-blue);
                    color: white;
                    cursor: pointer;
                    font-weight: 600;
                }
                .btn-sm.btn-outline {
                    background: transparent;
                    color: var(--text-secondary);
                    border-color: var(--border-color);
                }
                .selected-count {
                    display: flex;
                    align-items: center;
                    gap: 0.375rem;
                    padding: 0.5rem 0.75rem;
                    background: #EFF6FF;
                    color: var(--primary-blue);
                    font-size: 0.8rem;
                    font-weight: 600;
                    border-bottom: 1px solid var(--border-color);
                }
                .user-list {
                    max-height: 280px;
                    overflow-y: auto;
                }
                .user-item {
                    display: flex;
                    align-items: center;
                    gap: 0.75rem;
                    padding: 0.625rem 0.75rem;
                    border-bottom: 1px solid #F1F5F9;
                    cursor: pointer;
                    transition: background 0.15s;
                }
                .user-item:hover { background: #F8FAFC; }
                .user-item.selected { background: #EFF6FF; }
                .user-item:last-child { border-bottom: none; }
                .user-item input[type="checkbox"] {
                    accent-color: var(--primary-blue);
                    width: 16px;
                    height: 16px;
                }
                .user-info {
                    flex: 1;
                    display: flex;
                    flex-direction: column;
                }
                .user-name { font-weight: 500; font-size: 0.875rem; }
                .user-email { font-size: 0.75rem; color: var(--text-secondary); }
                .user-dept {
                    font-size: 0.7rem;
                    padding: 0.125rem 0.5rem;
                    background: #F1F5F9;
                    border-radius: 4px;
                    color: var(--text-secondary);
                    font-weight: 500;
                }
                .no-users {
                    text-align: center;
                    padding: 2rem;
                    color: var(--text-secondary);
                    font-size: 0.875rem;
                }

                /* Status Card */
                .status-section-title {
                    margin: 0 0 0.75rem 0;
                    font-size: 0.9rem;
                    color: var(--text-main);
                }
                .status-list { display: flex; flex-direction: column; gap: 0.75rem; }
                .status-item {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding-bottom: 0.5rem;
                    border-bottom: 1px dashed var(--border-color);
                }
                .status-item:last-child { border-bottom: none; }
                .status-item .label { color: var(--text-secondary); font-size: 0.85rem; }
                .status-item .value { font-weight: 600; }

                .badge {
                    padding: 0.25rem 0.75rem;
                    border-radius: 20px;
                    font-size: 0.75rem;
                    font-weight: 600;
                }
                .badge-green { background: #DCFCE7; color: #166534; }
                .badge-red { background: #FEE2E2; color: #991B1B; }
                .badge-blue { background: #DBEAFE; color: #1E40AF; }

                .mini-link {
                    font-size: 0.8rem;
                    color: var(--primary-blue);
                    font-weight: 500;
                    text-decoration: none;
                }
                .mini-link:hover { text-decoration: underline; }

                .guide-card {
                    margin-top: 1.5rem;
                    background: #FFFBEB;
                    border: 1px solid #FEF3C7;
                }
                .guide-card h4 { color: #92400E; margin-bottom: 1rem; display: flex; align-items: center; gap: 0.5rem; }
                .guide-card ul { padding-left: 1.25rem; color: #92400E; font-size: 0.9rem; }
                .guide-card li { margin-bottom: 0.5rem; }

                .btn-lg {
                    width: 100%;
                    padding: 1rem;
                    font-size: 1.1rem;
                    gap: 0.75rem;
                }

                @media (max-width: 900px) {
                    .deployment-grid { grid-template-columns: 1fr; }
                    .version-badges { flex-direction: column; }
                    .target-options { grid-template-columns: 1fr; }
                }
            `}</style>
        </Layout>
    );
};

export default AppUpdates;
