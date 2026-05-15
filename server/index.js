const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const app = express();
const port = 3000;

// Ensure uploads directory exists natively
const uploadDir = path.join(__dirname, 'uploads');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

// Configure Multer for local disk storage
const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, uploadDir);
  },
  filename: function (req, file, cb) {
    // Generate a unique filename using timestamp
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, uniqueSuffix + path.extname(file.originalname));
  }
});

const upload = multer({ storage: storage });

// Apply basic middleware to parse incoming JSON metadata
app.use(express.json());

// Main upload endpoint matching the Flutter app's FormData schema
app.post('/upload', upload.single('file'), (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: 'No file uploaded.' });
    }

    // Access the attached YOLO metadata sent from Dio if it exists
    let metadata = null;
    if (req.body.metadata) {
      try {
        // Dio might send it as a stringified JSON property
        metadata = JSON.parse(req.body.metadata);
      } catch (e) {
        metadata = req.body.metadata; // Fallback plain object
      }
    }
    
    console.log(`\n✅ Received file: ${req.file.filename}`);
    if (metadata) {
       console.log('📦 Attached YOLO Metadata:', metadata);
    }

    res.status(200).json({
      message: 'File successfully processed and stored!',
      fileName: req.file.filename
    });
  } catch (error) {
    console.error('❌ Upload Validation Error:', error);
    res.status(500).json({ error: 'Server error processing upload.' });
  }
});

const os = require('os');
app.listen(port, '0.0.0.0', () => {
  // Dynamically find the laptop's Local IP for the console output
  const interfaces = os.networkInterfaces();
  let localIp = 'localhost';
  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name]) {
      if (iface.family === 'IPv4' && !iface.internal) {
        localIp = iface.address;
      }
    }
  }

  console.log(`🚀 Upload server successfully started!`);
  console.log(`📂 Listening for uploads remotely at: http://${localIp}:${port}/upload`);
  console.log(`📂 Listening for uploads locally at:  http://localhost:${port}/upload`);
});
