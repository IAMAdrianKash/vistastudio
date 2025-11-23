# Webstudio Deployment Guide for Coolify

This guide will walk you through deploying your Webstudio fork to Coolify.

## Prerequisites

- Coolify instance up and running
- Your forked repository URL
- Domain name (optional, but recommended)

---

## Step 1: Set Up PostgreSQL Database

1. **In Coolify Dashboard:**
   - Navigate to your project
   - Click "**+ New Resource**"
   - Select "**PostgreSQL**"

2. **Configure Database:**
   - **Name**: `webstudio-db`
   - **Version**: PostgreSQL 15 or higher
   - **Database Name**: `webstudio`
   - **Username**: `webstudio_user` (or your choice)
   - **Password**: Generate a strong password
   - Click "**Create**"

3. **Note the Connection Details:**
   - Internal URL: `postgresql://webstudio_user:YOUR_PASSWORD@webstudio-db:5432/webstudio`
   - You'll need this for environment variables

---

## Step 2: Create the Application in Coolify

1. **Add New Application:**
   - Click "**+ New Resource**"
   - Select "**Application**"
   - Choose "**Git Repository**"

2. **Configure Repository:**
   - **Repository URL**: `https://github.com/YOUR_USERNAME/vistastudio`
   - **Branch**: `claude/study-session-01KhjC3SyPKrG9YfFCTctTcD` (or your preferred branch)
   - **Build Pack**: Select "**Dockerfile**"

3. **Basic Settings:**
   - **Name**: `webstudio-builder`
   - **Port**: `3000`
   - **Dockerfile Location**: `/Dockerfile` (root of repo)

---

## Step 3: Configure Environment Variables

In Coolify, go to your application's "**Environment Variables**" section and add:

### Required Variables

```bash
# Database Connections
DATABASE_URL=postgresql://webstudio_user:YOUR_PASSWORD@webstudio-db:5432/webstudio?pgbouncer=true
DIRECT_URL=postgresql://webstudio_user:YOUR_PASSWORD@webstudio-db:5432/webstudio

# Authentication & Security
AUTH_SECRET=<generate-64-char-hex-string>
# Generate with: openssl rand -hex 32

# Deployment Configuration
DEPLOYMENT_ENVIRONMENT=production
DEPLOYMENT_URL=https://your-domain.com
PORT=3000
NODE_ENV=production

# Features
FEATURES=*
USER_PLAN=pro

# PostgREST (if you want API access)
POSTGREST_URL=http://localhost:3000
POSTGREST_API_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImttZHBpeHpvcWlpcmJtcGRpcHB5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE2NjYzMzY0MjgsImV4cCI6MTk4MTkxMjQyOH0.jjeYvTDrWP9pV7dfZr6fptualNQ3aR13kuPhvT25Sso

# Asset Restrictions
MAX_ASSETS_PER_PROJECT=50
```

### Optional Variables (Add as Needed)

```bash
# GitHub OAuth (for user authentication)
GH_CLIENT_ID=your_github_client_id
GH_CLIENT_SECRET=your_github_client_secret

# Google OAuth
GOOGLE_CLIENT_ID=your_google_client_id
GOOGLE_CLIENT_SECRET=your_google_client_secret

# S3 Storage (for assets)
S3_ENDPOINT=https://s3.amazonaws.com
S3_REGION=us-east-1
S3_BUCKET=your-bucket-name
S3_ACCESS_KEY_ID=your_access_key
S3_SECRET_ACCESS_KEY=your_secret_key
S3_ACL=public-read

# Image Optimization
RESIZE_ORIGIN=https://your-cloudflare-worker.com

# Max Upload Size (in MB)
MAX_UPLOAD_SIZE=10

# Publisher Configuration
PUBLISHER_HOST=wstd.work
BUILD_ORIGIN=https://your-domain.com

# AI Features (optional)
OPENAI_KEY=your_openai_key
OPENAI_ORG=your_openai_org
```

---

## Step 4: Configure Build Settings

In Coolify's build configuration:

1. **Build Command**: (Leave empty - Dockerfile handles it)
2. **Start Command**: (Leave empty - Dockerfile handles it)
3. **Health Check Path**: `/health` (if available)

---

## Step 5: Run Database Migrations

**Option A: Manual Migration (Recommended for first deployment)**

1. After the application is built but before starting:
   - In Coolify, go to "**Terminal**" for your application
   - Run:
     ```bash
     pnpm migrations migrate
     ```

**Option B: Automatic Migration on Startup**

Modify the Dockerfile CMD to run migrations first:
```dockerfile
CMD ["sh", "-c", "pnpm migrations migrate && pnpm --filter=@webstudio-is/builder start"]
```

---

## Step 6: Deploy

1. Click "**Deploy**"
2. Monitor the build logs
3. Wait for deployment to complete (first build may take 10-15 minutes)

---

## Step 7: Configure Domain (Optional)

1. In Coolify, go to your application's "**Domains**" section
2. Add your domain: `your-domain.com`
3. Enable SSL (Let's Encrypt)
4. Update `DEPLOYMENT_URL` environment variable to match your domain

---

## Step 8: Verify Deployment

1. Visit your application URL
2. You should see the Webstudio login/dashboard
3. If `DEV_LOGIN=true` is set, you can use dev login

---

## Troubleshooting

### Build Fails

**Error: "pnpm: not found"**
- Ensure Dockerfile includes pnpm installation
- Check Coolify build logs

**Error: "Cannot find module"**
- Verify all dependencies are installed
- Check pnpm-lock.yaml is committed

### Database Connection Issues

**Error: "Connection refused"**
- Verify DATABASE_URL and DIRECT_URL are correct
- Check PostgreSQL service is running
- Ensure internal networking is enabled in Coolify

### Application Won't Start

**Error: "Port already in use"**
- Verify PORT environment variable matches Dockerfile EXPOSE
- Default is 3000

**Error: "Missing environment variable"**
- Check all required env vars are set
- Verify AUTH_SECRET is properly generated

### Migration Errors

**Error: "Migration failed"**
- Ensure DIRECT_URL is set (not pooled connection)
- Check PostgreSQL user has proper permissions
- Try running migrations manually via terminal

---

## Post-Deployment Configuration

### Enable OAuth Authentication

1. **GitHub OAuth:**
   - Go to GitHub Settings → Developer Settings → OAuth Apps
   - Create new OAuth app
   - Set callback URL: `https://your-domain.com/auth/github/callback`
   - Add `GH_CLIENT_ID` and `GH_CLIENT_SECRET` to env vars

2. **Google OAuth:**
   - Go to Google Cloud Console
   - Create OAuth 2.0 credentials
   - Set callback URL: `https://your-domain.com/auth/google/callback`
   - Add `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` to env vars

### Configure S3 Storage (for assets)

1. Create an S3 bucket (AWS, Cloudflare R2, or compatible)
2. Set CORS policy to allow uploads
3. Add S3 environment variables
4. Restart application

### Set Up Image Optimization

1. Deploy Cloudflare Worker for image resizing
2. Add `RESIZE_ORIGIN` environment variable
3. Restart application

---

## Scaling Considerations

### For Production Use:

1. **Enable Connection Pooling:**
   - Use PgBouncer in `DATABASE_URL`
   - Keep `DIRECT_URL` for migrations only

2. **Add Redis (for sessions):**
   - Create Redis service in Coolify
   - Update session configuration

3. **External Storage:**
   - Configure S3 or R2 for assets
   - Set appropriate CORS policies

4. **CDN:**
   - Use Cloudflare or similar CDN
   - Configure `ASSET_CDN_URL`

5. **Monitoring:**
   - Set up health checks
   - Configure alerts

---

## Updating Your Deployment

1. Push changes to your GitHub repository
2. In Coolify, click "**Redeploy**"
3. Monitor build logs
4. Run migrations if schema changed

---

## Backup Strategy

1. **Database Backups:**
   - Coolify provides automated PostgreSQL backups
   - Enable and configure in PostgreSQL service settings

2. **Asset Backups:**
   - If using S3, enable versioning
   - Configure backup policies

---

## Security Checklist

- [ ] Change default database credentials
- [ ] Generate strong `AUTH_SECRET`
- [ ] Enable SSL/HTTPS
- [ ] Configure proper CORS policies
- [ ] Set `SECURE_COOKIE=true` for HTTPS
- [ ] Disable `DEV_LOGIN` in production
- [ ] Review and restrict `FEATURES` flags
- [ ] Set up proper OAuth apps (don't use dev credentials)
- [ ] Configure firewall rules
- [ ] Enable database encryption at rest

---

## Getting Help

- **Webstudio Docs**: https://docs.webstudio.is
- **Coolify Docs**: https://coolify.io/docs
- **GitHub Issues**: https://github.com/webstudio-is/webstudio/issues

---

## Quick Reference: Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `DATABASE_URL` | Yes | PostgreSQL connection (pooled) |
| `DIRECT_URL` | Yes | PostgreSQL connection (direct) |
| `AUTH_SECRET` | Yes | Session encryption key |
| `DEPLOYMENT_ENVIRONMENT` | Yes | `production` |
| `DEPLOYMENT_URL` | Yes | Your domain URL |
| `PORT` | No | Server port (default: 3000) |
| `GH_CLIENT_ID` | No | GitHub OAuth client ID |
| `GH_CLIENT_SECRET` | No | GitHub OAuth secret |
| `S3_BUCKET` | No | S3 bucket for assets |
| `FEATURES` | No | Feature flags (* = all) |

---

## Next Steps

Once deployed, you can start making adjustments to the codebase. See the main README for development instructions.
