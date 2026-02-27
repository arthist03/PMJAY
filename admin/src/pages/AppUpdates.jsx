import { useState, useEffect } from 'react';
import { UploadCloud, Save, Smartphone, AlertTriangle, CheckCircle, FileUp, Info, ShieldAlert, History, Box, Link } from 'lucide-react';
import { toast } from 'react-hot-toast';
import { db, storage } from '../firebase';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { ref, uploadBytesResumable, getDownloadURL } from 'firebase/storage';
import '../styles/global.css';
import Sidebar from '../components/Sidebar';

const AppUpdates = () => {
    const [loading, setLoading] = useState(true);
    const [uploading, setUploading] = useState(false);
    const [uploadProgress, setUploadProgress] = useState(0);

    const [config, setConfig] = useState({
        android_version: '',
        apk_url: '',
        force_update: false,
        release_notes: ''
    });

    const [selectedFile, setSelectedFile] = useState(null);

    useEffect(() => {
        fetchConfig();
    }, []);

    const fetchConfig = async () => {
        try {
            const docRef = doc(db, 'app_config', 'deploy_config');
            const docSnap = await getDoc(docRef);

            if (docSnap.exists()) {
                setConfig(docSnap.data());
            } else {
                // Set defaults
                setConfig({
                    android_version: '1.0.0',
                    apk_url: '',
                    force_update: false,
                    release_notes: 'Initial Release'
                });
            }
        } catch (error) {
            console.error('Error fetching config:', error);
            toast.error('Failed to load configuration');
        } finally {
            setLoading(false);
        }
    };

    const handleFileChange = (e) => {
        if (e.target.files[0]) {
            setSelectedFile(e.target.files[0]);
        }
    };

    const handleUploadAndSave = async (e) => {
        e.preventDefault();
        if (!config.android_version) {
            toast.error('Version number is required');
            return;
        }
        if (!selectedFile && !config.apk_url) {
            toast.error('Please upload an APK or enter an update URL');
            return;
        }

        setUploading(true);
        const toastId = toast.loading('Starting deployment...');

        try {
            let downloadURL = config.apk_url;

            // 1. Upload APK if selected
            if (selectedFile) {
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
                        (error) => {
                            reject(error);
                        },
                        async () => {
                            downloadURL = await getDownloadURL(uploadTask.snapshot.ref);
                            resolve();
                        }
                    );
                });
            }

            // 2. Update Firestore
            toast.loading('Updating configuration...', { id: toastId });
            await setDoc(doc(db, 'app_config', 'deploy_config'), {
                ...config,
                apk_url: downloadURL,
                updated_at: new Date().toISOString()
            });

            toast.success(`Version ${config.android_version} deployed successfully!`, { id: toastId });
            setConfig(prev => ({ ...prev, apk_url: downloadURL }));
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
        <div className="main-layout">
            <Sidebar />
            <main className="main-content">
                <div className="loading-state">
                    <div className="spinner"></div>
                    <p>Loading deployment configuration...</p>
                </div>
            </main>
        </div>
    );

    return (
        <div className="main-layout">
            <Sidebar />
            <main className="main-content">
                <div className="page-container">
                    <header className="page-header">
                        <div className="header-content">
                            <div>
                                <h1 className="page-title">App Deployment</h1>
                                <p className="page-subtitle">Manage APP versions and OTA updates</p>
                            </div>
                            <div className="current-badge">
                                <span className="label">Live Version</span>
                                <span className="version">{config.android_version || 'v0.0.0'}</span>
                            </div>
                        </div>
                    </header>

                    <div className="deployment-grid">
                        {/* LEFT COLUMN: Update Form */}
                        <div className="main-column">
                            <form onSubmit={handleUploadAndSave} className="card deployment-card">
                                <div className="card-header">
                                    <div className="icon-wrapper bg-blue">
                                        <FileUp size={24} />
                                    </div>
                                    <div>
                                        <h3>New Release</h3>
                                        <p>Configure and deploy a new version</p>
                                    </div>
                                </div>

                                <div className="form-grid">
                                    <div className="form-group">
                                        <label>Version Number</label>
                                        <div className="input-wrapper">
                                            <Box size={18} className="input-icon" />
                                            <input
                                                type="text"
                                                value={config.android_version}
                                                onChange={(e) => setConfig({ ...config, android_version: e.target.value })}
                                                placeholder="e.g. 1.0.1"
                                                className="input-field with-icon"
                                                required
                                            />
                                        </div>
                                        <small className="hint">Must be higher than the previous version.</small>
                                    </div>

                                    <div className="form-group">
                                        <label>Update URL (Optional if uploading APK)</label>
                                        <div className="input-wrapper">
                                            <Link size={18} className="input-icon" />
                                            <input
                                                type="url"
                                                value={config.apk_url}
                                                onChange={(e) => setConfig({ ...config, apk_url: e.target.value })}
                                                placeholder="https://play.google.com/store/apps/details?id=..."
                                                className="input-field with-icon"
                                            />
                                        </div>
                                    </div>

                                    <div className="form-group checkbox-section">
                                        <label className={`checkbox-card ${config.force_update ? 'checked' : ''}`}>
                                            <input
                                                type="checkbox"
                                                checked={config.force_update}
                                                onChange={(e) => setConfig({ ...config, force_update: e.target.checked })}
                                            />
                                            <div className="checkbox-content">
                                                <div className="cb-header">
                                                    <ShieldAlert size={20} className={config.force_update ? 'text-red' : 'text-gray'} />
                                                    <span className="cb-title">Force Update</span>
                                                </div>
                                                <p className="cb-desc">Users will be blocked from using the app until they update.</p>
                                            </div>
                                        </label>
                                    </div>
                                </div>

                                <div className="form-group">
                                    <label>Release Notes</label>
                                    <textarea
                                        value={config.release_notes}
                                        onChange={(e) => setConfig({ ...config, release_notes: e.target.value })}
                                        rows={4}
                                        className="input-field"
                                        placeholder="- Added new feature X&#10;- Fixed bug Y&#10;- Improved performance"
                                    />
                                </div>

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

                                <div className="form-actions">
                                    <button type="submit" className="btn btn-primary btn-lg" disabled={uploading}>
                                        {uploading ? 'Deploying...' : 'Deploy Update'}
                                        {!uploading && <Save size={18} />}
                                    </button>
                                </div>
                            </form>
                        </div>

                        {/* RIGHT COLUMN: Info & Status */}
                        <div className="side-column">
                            <div className="card status-card">
                                <div className="card-header">
                                    <div className="icon-wrapper bg-green">
                                        <Smartphone size={24} />
                                    </div>
                                    <h3>Current Status</h3>
                                </div>
                                <div className="status-list">
                                    <div className="status-item">
                                        <span className="label">Live Version</span>
                                        <span className="value">{config.android_version || 'N/A'}</span>
                                    </div>
                                    <div className="status-item">
                                        <span className="label">Update Type</span>
                                        <span className={`badge ${config.force_update ? 'badge-red' : 'badge-green'}`}>
                                            {config.force_update ? 'Forced' : 'Optional'}
                                        </span>
                                    </div>
                                    <div className="status-item">
                                        <span className="label">Last Updated</span>
                                        <span className="value text-sm">
                                            {config.updated_at ? new Date(config.updated_at).toLocaleDateString() : 'Never'}
                                        </span>
                                    </div>
                                </div>
                                {config.apk_url && (
                                    <a href={config.apk_url} target="_blank" rel="noreferrer" className="download-link">
                                        <Link size={16} /> Open Update Link
                                    </a>
                                )}
                            </div>

                            <div className="card guide-card">
                                <h4><Info size={18} /> Deployment Guide</h4>
                                <ul>
                                    <li>Increment the <strong>Version Number</strong> in your Flutter <code>pubspec.yaml</code> before building.</li>
                                    <li>Ensure the version entered here matches the built APK.</li>
                                    <li>Use <strong>Force Update</strong> sparingly to avoid disrupting users.</li>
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

                    .current-badge {
                        background: var(--white);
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
                        color: var(--primary-blue);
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
                    }
                    .bg-blue { background: linear-gradient(135deg, #3B82F6, #2563EB); }
                    .bg-green { background: linear-gradient(135deg, #10B981, #059669); }

                    /* Form Inputs */
                    .input-wrapper { position: relative; }
                    .input-icon {
                        position: absolute;
                        left: 1rem;
                        top: 50%;
                        transform: translateY(-50%);
                        color: var(--text-secondary);
                    }
                    .input-field.with-icon { padding-left: 3rem; }

                    /* Checkbox Card */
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

                    /* Upload Zone */
                    .upload-zone {
                        border: 2px dashed var(--border-color);
                        border-radius: var(--radius-lg);
                        padding: 2rem;
                        background: #F8FAFC;
                        transition: all 0.2s;
                        cursor: pointer;
                    }
                    .upload-zone:hover {
                        background: #F1F5F9;
                        border-color: var(--primary-blue);
                    }
                    .upload-zone.has-file {
                        background: #EFF6FF;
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
                        background: white;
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

                    /* Progress Bar */
                    .progress-container { margin-top: 1rem; }
                    .progress-info { display: flex; justify-content: space-between; font-size: 0.875rem; margin-bottom: 0.5rem; }
                    .progress-bar-bg { height: 8px; background: #E2E8F0; border-radius: 4px; overflow: hidden; }
                    .progress-bar-fill { height: 100%; background: var(--primary-blue); transition: width 0.3s ease; }

                    /* Status Card */
                    .status-list { display: flex; flex-direction: column; gap: 1rem; }
                    .status-item { display: flex; justify-content: space-between; align-items: center; padding-bottom: 0.5rem; border-bottom: 1px dashed var(--border-color); }
                    .status-item:last-child { border-bottom: none; }
                    .status-item .label { color: var(--text-secondary); font-size: 0.9rem; }
                    .status-item .value { font-weight: 600; }
                    
                    .badge {
                        padding: 0.25rem 0.75rem;
                        border-radius: 20px;
                        font-size: 0.75rem;
                        font-weight: 600;
                    }
                    .badge-green { background: #DCFCE7; color: #166534; }
                    .badge-red { background: #FEE2E2; color: #991B1B; }

                    .download-link {
                        display: flex;
                        align-items: center;
                        justify-content: center;
                        gap: 0.5rem;
                        margin-top: 1.5rem;
                        padding: 0.75rem;
                        background: #F0FDF4;
                        color: #166534;
                        border-radius: var(--radius-md);
                        font-weight: 500;
                        transition: background 0.2s;
                    }
                    .download-link:hover { background: #DCFCE7; }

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
                    }
                `}</style>
            </main>
        </div>
    );
};

export default AppUpdates;
